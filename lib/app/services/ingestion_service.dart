import 'dart:async';

import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import '../data/defaults.dart';
import '../models/entities.dart';
import '../models/transaction.dart';
import 'category_service.dart';
import 'core/template_engine.dart';
import 'ledger_service.dart';
import 'review_service.dart';
import 'sender_service.dart';
import 'template_service.dart';

enum IngestStatus { added, duplicate, needsReview, unmatched, ignored }

class IngestOutcome {
  final IngestStatus status;
  final LedgerTransaction? txn;
  final ParsedSms? parsed;
  const IngestOutcome(this.status, {this.txn, this.parsed});
}

/// The single pipeline every message goes through, whatever the platform or
/// entry point (Android SMS, inbox sync, paste, iOS share sheet, Shortcuts):
///
///   whitelist gate -> duplicate guard -> template parse -> (needs review)
///   -> account/balance update -> transfer pairing -> category suggestion
///   -> category prompt
class IngestionService extends GetxService {
  final SenderService _senders = Get.find();
  final TemplateService _templates = Get.find();
  final LedgerService _ledger = Get.find();
  final ReviewService _review = Get.find();
  final CategoryService _categories = Get.find();

  /// Emits ids of new transactions that should trigger a category prompt.
  final _promptController = StreamController<String>.broadcast();
  Stream<String> get promptRequests => _promptController.stream;

  @override
  void onInit() {
    super.onInit();
    // When templates change (OTA update, user edit), retry the review queue.
    debounce(_templates.revision, (_) => reparseReviewQueue(),
        time: const Duration(milliseconds: 800));
  }

  @override
  void onClose() {
    _promptController.close();
    super.onClose();
  }

  /// [bulk] = historical import: no per-item prompts; confident suggestions
  /// are applied automatically, the rest land in "uncategorized".
  /// [requireWhitelist] is false when the user explicitly pasted/shared text.
  IngestOutcome ingest(
    IncomingMessage m, {
    bool bulk = false,
    bool requireWhitelist = true,
    bool queueUnmatched = true,
  }) {
    final body = m.body.trim();
    if (body.isEmpty) return const IngestOutcome(IngestStatus.ignored);
    final hasSender = m.sender.trim().isNotEmpty;
    if (requireWhitelist && (!hasSender || !_senders.isWhitelisted(m.sender))) {
      return const IngestOutcome(IngestStatus.ignored);
    }

    final fp = TemplateEngine.fingerprint(m.sender, body);
    if (_ledger.hasFingerprint(fp)) {
      return const IngestOutcome(IngestStatus.duplicate);
    }

    final parsed = _templates.engine
        .parse(hasSender ? m.sender : null, body, _templates.activeTemplates);
    if (parsed == null) {
      if (!queueUnmatched) return const IngestOutcome(IngestStatus.unmatched);
      if (_review.hasFingerprint(fp)) {
        return const IngestOutcome(IngestStatus.duplicate);
      }
      _review.add(ReviewItem(
        id: const Uuid().v4(),
        sender: hasSender ? m.sender : '?',
        body: body,
        receivedAt: m.receivedAt,
        source: m.source,
        fingerprint: fp,
      ));
      return const IngestOutcome(IngestStatus.needsReview);
    }

    final provider = parsed.template.provider;
    if (_ledger.hasReference(provider, parsed.reference, parsed.type)) {
      return IngestOutcome(IngestStatus.duplicate, parsed: parsed);
    }

    final account = _ledger.ensureAccount(
      id: parsed.accountId,
      provider: provider,
      providerName: parsed.template.providerName,
      kind: parsed.template.accountKind,
      mask: parsed.accountMask,
      currency: parsed.currency,
    );
    if (parsed.balance != null) {
      _ledger.applyBalance(account.id, parsed.balance!, m.receivedAt);
    }

    var txn = LedgerTransaction(
      id: const Uuid().v4(),
      type: parsed.type,
      amount: parsed.amount,
      currency: parsed.currency,
      balanceAfter: parsed.balance,
      accountId: account.id,
      provider: provider,
      sender: hasSender ? m.sender : parsed.template.providerName,
      counterparty: parsed.counterparty,
      reference: parsed.reference,
      timestamp: m.receivedAt,
      rawText: body,
      templateId: parsed.template.id,
      fingerprint: fp,
      source: m.source,
    );

    if (bulk) {
      final s = _categories.suggest(txn, _ledger.transactions);
      if (s != null && s.confident) {
        txn = txn.copyWith(categoryId: s.categoryId);
      }
    }

    final stored = _ledger.add(txn);
    if (!bulk && !stored.isTransfer) _promptController.add(stored.id);
    return IngestOutcome(IngestStatus.added, txn: stored, parsed: parsed);
  }

  /// Balance-only intake for an SMS older than the import window: creates the
  /// account with the SMS's reported balance, without recording a
  /// transaction. Only for accounts the import hasn't created yet (a newer
  /// SMS inside the window always wins). Returns true if an account was
  /// seeded.
  bool seedBalance(IncomingMessage m) {
    final body = m.body.trim();
    if (body.isEmpty) return false;
    final hasSender = m.sender.trim().isNotEmpty;
    final parsed = _templates.engine
        .parse(hasSender ? m.sender : null, body, _templates.activeTemplates);
    if (parsed == null || parsed.balance == null) return false;
    if (_ledger.accounts[parsed.accountId] != null) return false;
    final account = _ledger.ensureAccount(
      id: parsed.accountId,
      provider: parsed.template.provider,
      providerName: parsed.template.providerName,
      kind: parsed.template.accountKind,
      mask: parsed.accountMask,
      currency: parsed.currency,
    );
    _ledger.applyBalance(account.id, parsed.balance!, m.receivedAt);
    return true;
  }

  /// Suggestion shown pre-selected in the category prompt.
  String? suggestFor(LedgerTransaction t) {
    final parsedHint = t.templateId != null &&
        _templates.templates.any((tpl) =>
            tpl.id == t.templateId &&
            tpl.transferKeywords
                .any((k) => (t.rawText ?? '').toLowerCase().contains(k.toLowerCase())));
    if (parsedHint) return kTransferCategoryId;
    return _categories.suggest(t, _ledger.transactions)?.categoryId;
  }

  /// Re-runs the Needs Review queue against the current templates.
  int reparseReviewQueue() {
    var resolved = 0;
    for (final item in _review.items.toList()) {
      final out = ingest(item.toMessage(),
          bulk: true, requireWhitelist: false, queueUnmatched: false);
      if (out.status == IngestStatus.added ||
          out.status == IngestStatus.duplicate) {
        _review.remove(item.id);
        if (out.status == IngestStatus.added) resolved++;
      }
    }
    return resolved;
  }

  /// Re-parses stored SMS-derived transactions after template changes while
  /// preserving user data (category, transfer flag, note).
  int reparseTransactions() {
    var changed = 0;
    for (final t in _ledger.transactions.toList()) {
      final raw = t.rawText;
      if (raw == null || t.source == TxnSource.manual) continue;
      final p = _templates.engine.parse(
          t.sender.isEmpty ? null : t.sender, raw, _templates.activeTemplates);
      if (p == null) continue;
      if (p.amount == t.amount &&
          p.type == t.type &&
          p.counterparty == t.counterparty &&
          p.balance == t.balanceAfter &&
          p.template.id == t.templateId) {
        continue;
      }
      _ledger.update(t.copyWith(
        type: p.type,
        amount: p.amount,
        currency: p.currency,
        balanceAfter: p.balance,
        counterparty: p.counterparty,
        reference: p.reference,
        templateId: p.template.id,
      ));
      changed++;
    }
    return changed;
  }

  /// Manual entry (no SMS).
  LedgerTransaction addManual({
    required TxnType type,
    required double amount,
    required String accountId,
    String? counterparty,
    String? categoryId,
    String? note,
    DateTime? at,
  }) {
    final acct = _ledger.accounts[accountId];
    final t = LedgerTransaction(
      id: const Uuid().v4(),
      type: type,
      amount: amount,
      currency: acct?.currency ?? 'ETB',
      accountId: accountId,
      provider: acct?.provider ?? 'manual',
      sender: acct?.name ?? 'manual',
      counterparty: counterparty,
      timestamp: at ?? DateTime.now(),
      source: TxnSource.manual,
      categoryId: categoryId,
      categoryConfirmed: categoryId != null,
      note: note,
    );
    return _ledger.add(t);
  }
}
