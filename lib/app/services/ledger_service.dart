import 'package:get/get.dart';

import '../data/app_config.dart';
import '../data/defaults.dart';
import '../models/entities.dart';
import '../models/transaction.dart';
import 'core/period.dart';
import 'core/template_engine.dart';
import 'core/transfer_detector.dart';
import 'storage_service.dart';

class PeriodTotals {
  final double debit;
  final double credit;
  final int count;
  const PeriodTotals(this.debit, this.credit, this.count);
  double get net => credit - debit;
}

/// Transactions, accounts and balances. Single source of truth for analytics.
class LedgerService extends GetxService {
  final StorageService _storage = Get.find();

  /// Newest first.
  final transactions = <LedgerTransaction>[].obs;
  final accounts = <String, Account>{}.obs;

  final Set<String> _fingerprints = {};
  final Set<String> _references = {};

  LedgerService init() {
    transactions.assignAll(_storage
        .readList(StorageKeys.transactions)
        .map(LedgerTransaction.fromJson));
    _sortTxns();
    accounts.assignAll({
      for (final a in _storage.readList(StorageKeys.accounts).map(Account.fromJson))
        a.id: a
    });
    _mergeDuplicateAccounts();
    _reindex();
    return this;
  }

  void _reindex() {
    _fingerprints
      ..clear()
      ..addAll(transactions.map((t) => t.fingerprint).whereType<String>());
    _references
      ..clear()
      ..addAll(transactions
          .where((t) => t.reference != null)
          .map((t) => _refKey(t.provider, t.reference!, t.type)));
  }

  static String _refKey(String provider, String ref, TxnType type) =>
      '$provider|${ref.toUpperCase()}|${type.name}';

  bool hasFingerprint(String fp) => _fingerprints.contains(fp);

  /// Same provider + reference + direction = same movement, even when the
  /// bank sends both an English and an Amharic copy of the SMS.
  bool hasReference(String provider, String? ref, TxnType type) =>
      ref != null && _references.contains(_refKey(provider, ref, type));

  LedgerTransaction? byId(String id) =>
      transactions.firstWhereOrNull((t) => t.id == id);

  /// The account an SMS belongs to. A message without an account number
  /// (provider:main) goes to the provider's account when there is only one,
  /// so it is not counted twice in the total.
  String resolveAccountId(String provider, String? mask) {
    final id = ParsedSms.accountIdFor(provider, mask);
    if (!_isMain(id)) return id;
    final numbered = accounts.values
        .where((a) => a.provider == provider && !_isMain(a.id))
        .toList();
    return numbered.length == 1 ? numbered.single.id : id;
  }

  Account ensureAccount({
    required String provider,
    required String providerName,
    required String kind,
    String? mask,
  }) {
    final id = resolveAccountId(provider, mask);
    final existing = accounts[id];
    if (existing != null) return existing;
    final tail = ParsedSms.accountTail(mask);
    accounts[id] = Account(
        id: id,
        provider: provider,
        name: tail == null ? providerName : '$providerName ••$tail',
        kind: kind,
        mask: mask,
        currency: AppConfig.currency);
    // A new numbered account absorbs the provider's unnumbered one.
    if (!_mergeDuplicateAccounts()) _persistAccounts();
    return accounts[id]!;
  }

  void setIncludeInTotal(String accountId, bool value) {
    final a = accounts[accountId];
    if (a == null) return;
    updateAccount(a.copyWith(includeInTotal: value));
  }

  static bool _isMain(String id) => id.endsWith(':main');

  /// Merges accounts that are the same real account: ids that differ only in
  /// how the number was masked (cbe:1*****6789 / cbe:1000****6789), and a
  /// provider:main next to the provider's only numbered account. Moves their
  /// transactions over and keeps the most recent balance. Returns true if
  /// anything changed.
  bool _mergeDuplicateAccounts() {
    final merged = <String, Account>{};
    final remap = <String, String>{};
    for (final a in accounts.values) {
      final id = ParsedSms.accountIdFor(a.provider, a.mask);
      final prev = merged[id];
      merged[id] = prev == null ? _combine(a, a, id) : _combine(prev, a, id);
      if (a.id != id) remap[a.id] = id;
    }
    for (final main in merged.values.where((a) => _isMain(a.id)).toList()) {
      final numbered = merged.values
          .where((a) => a.provider == main.provider && !_isMain(a.id))
          .toList();
      if (numbered.length != 1) continue;
      final target = numbered.single;
      merged[target.id] = _combine(target, main, target.id);
      merged.remove(main.id);
      remap.updateAll((_, v) => v == main.id ? target.id : v);
      remap[main.id] = target.id;
    }
    if (remap.isEmpty) return false;
    accounts.assignAll(merged);
    for (var i = 0; i < transactions.length; i++) {
      final to = remap[transactions[i].accountId];
      if (to != null) transactions[i] = transactions[i].copyWith(accountId: to);
    }
    _persistAccounts();
    _persistTxns();
    return true;
  }

  /// [a] and [b] as one account under [id]: [a]'s name and number, the newer
  /// balance, and left out of the total if either was.
  static Account _combine(Account a, Account b, String id) {
    final bNewer = b.balanceAt != null &&
        (a.balanceAt == null || b.balanceAt!.isAfter(a.balanceAt!));
    final named = a.mask == null && b.mask != null ? b : a;
    final latest = bNewer ? b : a;
    return Account(
      id: id,
      provider: a.provider,
      name: named.name,
      kind: named.kind,
      mask: named.mask,
      balance: latest.balance,
      balanceAt: latest.balanceAt,
      currency: AppConfig.currency,
      includeInTotal: a.includeInTotal && b.includeInTotal,
    );
  }

  /// Applies an SMS-reported balance only if it is not older than the
  /// current one (historical imports must not overwrite fresher balances).
  void applyBalance(String accountId, double balance, DateTime at) {
    final a = accounts[accountId];
    if (a == null) return;
    if (a.balanceAt != null && at.isBefore(a.balanceAt!)) return;
    accounts[accountId] = a.copyWith(balance: balance, balanceAt: at);
    _persistAccounts();
  }

  void updateAccount(Account a) {
    accounts[a.id] = a;
    _persistAccounts();
  }

  /// Adds a transaction; auto-pairs internal transfers.
  /// Returns the stored transaction (possibly flagged as transfer).
  LedgerTransaction add(LedgerTransaction t) {
    var stored = t;
    final pair = TransferDetector.findPair(t, transactions);
    if (pair != null) {
      final pairId = 'tp_${t.id}';
      stored = t.copyWith(
          isTransfer: true,
          transferPairId: pairId,
          categoryId: kTransferCategoryId,
          categoryConfirmed: true);
      _replace(pair.copyWith(
          isTransfer: true,
          transferPairId: pairId,
          categoryId: kTransferCategoryId,
          categoryConfirmed: true));
    }
    transactions.add(stored);
    if (stored.fingerprint != null) _fingerprints.add(stored.fingerprint!);
    if (stored.reference != null) {
      _references.add(_refKey(stored.provider, stored.reference!, stored.type));
    }
    _sortTxns();
    _persistTxns();
    return stored;
  }

  void update(LedgerTransaction t) {
    _replace(t);
    _sortTxns();
    _persistTxns();
  }

  void _replace(LedgerTransaction t) {
    final i = transactions.indexWhere((e) => e.id == t.id);
    if (i >= 0) transactions[i] = t;
  }

  void setCategory(String id, String categoryId) {
    final t = byId(id);
    if (t == null) return;
    update(t.copyWith(categoryId: categoryId, categoryConfirmed: true));
  }

  /// Manually flag/unflag an internal transfer (and its paired leg).
  void setTransfer(String id, bool value) {
    final t = byId(id);
    if (t == null) return;
    if (!value && t.transferPairId != null) {
      for (final p in transactions.where((e) => e.transferPairId == t.transferPairId).toList()) {
        _replace(p.copyWith(
            isTransfer: false,
            clearPair: true,
            clearCategory: p.categoryId == kTransferCategoryId,
            categoryConfirmed: p.categoryId == kTransferCategoryId ? false : null));
      }
    } else {
      _replace(t.copyWith(
          isTransfer: value,
          categoryId: value ? kTransferCategoryId : null,
          clearCategory: !value && t.categoryId == kTransferCategoryId,
          categoryConfirmed: value ? true : null));
    }
    _persistTxns();
  }

  void delete(String id) {
    transactions.removeWhere((t) => t.id == id);
    _reindex();
    _persistTxns();
  }

  void replaceAll(List<LedgerTransaction> txns, List<Account> accts) {
    transactions.assignAll(txns);
    accounts.assignAll({for (final a in accts) a.id: a});
    _sortTxns();
    _mergeDuplicateAccounts();
    _reindex();
    _persistTxns();
    _persistAccounts();
  }

  // ---- analytics -------------------------------------------------------------

  double get totalBalance => accounts.values
      .where((a) => a.includeInTotal)
      .fold(0.0, (s, a) => s + a.balance);

  Iterable<LedgerTransaction> inRange(DateRange r) =>
      transactions.where((t) => r.contains(t.timestamp));

  /// Spending/income totals exclude internal transfers.
  PeriodTotals totals(DateRange r) {
    var d = 0.0, c = 0.0, n = 0;
    for (final t in inRange(r)) {
      if (t.isTransfer) continue;
      n++;
      t.isDebit ? d += t.amount : c += t.amount;
    }
    return PeriodTotals(d, c, n);
  }

  Map<String?, double> byCategory(DateRange r, TxnType type) {
    final m = <String?, double>{};
    for (final t in inRange(r)) {
      if (t.isTransfer || t.type != type) continue;
      m[t.categoryId] = (m[t.categoryId] ?? 0) + t.amount;
    }
    return m;
  }

  List<LedgerTransaction> get uncategorized => transactions
      .where((t) => t.categoryId == null && !t.isTransfer)
      .toList(growable: false);

  void _sortTxns() => transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));

  void _persistTxns() => _storage.writeList(
      StorageKeys.transactions, transactions.map((e) => e.toJson()));

  void _persistAccounts() => _storage.writeList(
      StorageKeys.accounts, accounts.values.map((e) => e.toJson()));
}
