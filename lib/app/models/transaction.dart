enum TxnType { debit, credit }

/// How a message entered the app. Downstream processing is identical.
enum TxnSource { androidSms, androidInbox, paste, share, shortcut, manual }

class LedgerTransaction {
  final String id;
  final TxnType type;
  final double amount;
  final String currency;
  final double? balanceAfter;
  final String accountId;
  final String provider;
  final String sender;
  final String? counterparty;
  final String? reference;
  final DateTime timestamp;
  final String? rawText;
  final String? templateId;
  final String? fingerprint;
  final TxnSource source;
  final String? categoryId;

  /// True once the user picked/confirmed the category (feeds auto-suggestion).
  final bool categoryConfirmed;
  final bool isTransfer;
  final String? transferPairId;
  final String? note;

  const LedgerTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.currency,
    this.balanceAfter,
    required this.accountId,
    required this.provider,
    required this.sender,
    this.counterparty,
    this.reference,
    required this.timestamp,
    this.rawText,
    this.templateId,
    this.fingerprint,
    required this.source,
    this.categoryId,
    this.categoryConfirmed = false,
    this.isTransfer = false,
    this.transferPairId,
    this.note,
  });

  bool get isDebit => type == TxnType.debit;

  factory LedgerTransaction.fromJson(Map<String, dynamic> j) =>
      LedgerTransaction(
        id: j['id'] as String,
        type: TxnType.values.byName(j['type'] as String),
        amount: (j['amount'] as num).toDouble(),
        currency: (j['currency'] as String?) ?? 'ETB',
        balanceAfter: (j['balanceAfter'] as num?)?.toDouble(),
        accountId: j['accountId'] as String,
        provider: (j['provider'] as String?) ?? 'manual',
        sender: (j['sender'] as String?) ?? '',
        counterparty: j['counterparty'] as String?,
        reference: j['reference'] as String?,
        timestamp: DateTime.parse(j['timestamp'] as String),
        rawText: j['rawText'] as String?,
        templateId: j['templateId'] as String?,
        fingerprint: j['fingerprint'] as String?,
        source: TxnSource.values.byName((j['source'] as String?) ?? 'manual'),
        categoryId: j['categoryId'] as String?,
        categoryConfirmed: (j['categoryConfirmed'] as bool?) ?? false,
        isTransfer: (j['isTransfer'] as bool?) ?? false,
        transferPairId: j['transferPairId'] as String?,
        note: j['note'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'currency': currency,
        'balanceAfter': balanceAfter,
        'accountId': accountId,
        'provider': provider,
        'sender': sender,
        'counterparty': counterparty,
        'reference': reference,
        'timestamp': timestamp.toIso8601String(),
        'rawText': rawText,
        'templateId': templateId,
        'fingerprint': fingerprint,
        'source': source.name,
        'categoryId': categoryId,
        'categoryConfirmed': categoryConfirmed,
        'isTransfer': isTransfer,
        'transferPairId': transferPairId,
        'note': note,
      };

  /// [clearPair] / [clearCategory] allow explicitly nulling optional fields.
  LedgerTransaction copyWith({
    TxnType? type,
    double? amount,
    String? currency,
    double? balanceAfter,
    String? accountId,
    String? counterparty,
    String? reference,
    DateTime? timestamp,
    String? templateId,
    String? categoryId,
    bool clearCategory = false,
    bool? categoryConfirmed,
    bool? isTransfer,
    String? transferPairId,
    bool clearPair = false,
    String? note,
  }) =>
      LedgerTransaction(
        id: id,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        currency: currency ?? this.currency,
        balanceAfter: balanceAfter ?? this.balanceAfter,
        accountId: accountId ?? this.accountId,
        provider: provider,
        sender: sender,
        counterparty: counterparty ?? this.counterparty,
        reference: reference ?? this.reference,
        timestamp: timestamp ?? this.timestamp,
        rawText: rawText,
        templateId: templateId ?? this.templateId,
        fingerprint: fingerprint,
        source: source,
        categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
        categoryConfirmed: categoryConfirmed ?? this.categoryConfirmed,
        isTransfer: isTransfer ?? this.isTransfer,
        transferPairId:
            clearPair ? null : (transferPairId ?? this.transferPairId),
        note: note ?? this.note,
      );
}
