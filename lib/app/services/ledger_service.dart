import 'package:get/get.dart';

import '../data/defaults.dart';
import '../models/entities.dart';
import '../models/transaction.dart';
import 'core/period.dart';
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

  Account ensureAccount({
    required String id,
    required String provider,
    required String providerName,
    required String kind,
    String? mask,
    required String currency,
  }) {
    final existing = accounts[id];
    if (existing != null) return existing;
    final digits = mask?.replaceAll(RegExp(r'[^0-9]'), '') ?? '';
    final tail = digits.isEmpty
        ? ''
        : ' ••${digits.length > 4 ? digits.substring(digits.length - 4) : digits}';
    final a = Account(
        id: id,
        provider: provider,
        name: '$providerName$tail',
        kind: kind,
        mask: mask,
        currency: currency);
    accounts[id] = a;
    _persistAccounts();
    return a;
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
