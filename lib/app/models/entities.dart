import 'transaction.dart';

/// A bank or mobile-money account whose balance is tracked from SMS.
class Account {
  final String id;
  final String provider;
  final String name;
  final String kind; // bank | mobile_money | cash
  final String? mask;
  final double balance;
  final DateTime? balanceAt;
  final String currency;
  final bool includeInTotal;

  const Account({
    required this.id,
    required this.provider,
    required this.name,
    required this.kind,
    this.mask,
    this.balance = 0,
    this.balanceAt,
    this.currency = 'ETB',
    this.includeInTotal = true,
  });

  factory Account.fromJson(Map<String, dynamic> j) => Account(
        id: j['id'] as String,
        provider: j['provider'] as String,
        name: j['name'] as String,
        kind: (j['kind'] as String?) ?? 'bank',
        mask: j['mask'] as String?,
        balance: (j['balance'] as num?)?.toDouble() ?? 0,
        balanceAt: j['balanceAt'] == null
            ? null
            : DateTime.parse(j['balanceAt'] as String),
        currency: (j['currency'] as String?) ?? 'ETB',
        includeInTotal: (j['includeInTotal'] as bool?) ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'provider': provider,
        'name': name,
        'kind': kind,
        'mask': mask,
        'balance': balance,
        'balanceAt': balanceAt?.toIso8601String(),
        'currency': currency,
        'includeInTotal': includeInTotal,
      };

  Account copyWith(
          {String? name,
          double? balance,
          DateTime? balanceAt,
          bool? includeInTotal}) =>
      Account(
        id: id,
        provider: provider,
        name: name ?? this.name,
        kind: kind,
        mask: mask,
        balance: balance ?? this.balance,
        balanceAt: balanceAt ?? this.balanceAt,
        currency: currency,
        includeInTotal: includeInTotal ?? this.includeInTotal,
      );
}

enum CategoryKind { expense, income, both }

class LedgerCategory {
  final String id;
  final String name;
  final String? nameAm;
  final String icon; // key into kCategoryIcons
  final int color;
  final int order;
  final CategoryKind kind;

  /// Keywords used as a last-resort suggestion when no history matches.
  final List<String> keywords;

  /// System categories (Transfers) can be renamed but not deleted.
  final bool system;

  const LedgerCategory({
    required this.id,
    required this.name,
    this.nameAm,
    required this.icon,
    required this.color,
    required this.order,
    this.kind = CategoryKind.both,
    this.keywords = const [],
    this.system = false,
  });

  String label(String lang) =>
      lang == 'am' && (nameAm?.isNotEmpty ?? false) ? nameAm! : name;

  bool appliesTo(TxnType t) =>
      kind == CategoryKind.both ||
      (t == TxnType.debit && kind == CategoryKind.expense) ||
      (t == TxnType.credit && kind == CategoryKind.income);

  factory LedgerCategory.fromJson(Map<String, dynamic> j) => LedgerCategory(
        id: j['id'] as String,
        name: j['name'] as String,
        nameAm: j['nameAm'] as String?,
        icon: (j['icon'] as String?) ?? 'other',
        color: (j['color'] as num?)?.toInt() ?? 0xFF607D8B,
        order: (j['order'] as num?)?.toInt() ?? 0,
        kind: CategoryKind.values.byName((j['kind'] as String?) ?? 'both'),
        keywords: (j['keywords'] as List?)?.cast<String>() ?? const [],
        system: (j['system'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'nameAm': nameAm,
        'icon': icon,
        'color': color,
        'order': order,
        'kind': kind.name,
        'keywords': keywords,
        'system': system,
      };

  LedgerCategory copyWith(
          {String? name,
          String? nameAm,
          String? icon,
          int? color,
          int? order,
          CategoryKind? kind}) =>
      LedgerCategory(
        id: id,
        name: name ?? this.name,
        nameAm: nameAm ?? this.nameAm,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        order: order ?? this.order,
        kind: kind ?? this.kind,
        keywords: keywords,
        system: system,
      );
}

/// A trusted SMS source. Only messages from active senders are processed.
class WhitelistedSender {
  final String id;
  final String address; // name, shortcode or phone number
  final String label;
  final bool active;

  const WhitelistedSender({
    required this.id,
    required this.address,
    required this.label,
    this.active = true,
  });

  factory WhitelistedSender.fromJson(Map<String, dynamic> j) =>
      WhitelistedSender(
        id: j['id'] as String,
        address: j['address'] as String,
        label: (j['label'] as String?) ?? j['address'] as String,
        active: (j['active'] as bool?) ?? true,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'address': address, 'label': label, 'active': active};

  WhitelistedSender copyWith({String? address, String? label, bool? active}) =>
      WhitelistedSender(
        id: id,
        address: address ?? this.address,
        label: label ?? this.label,
        active: active ?? this.active,
      );
}

/// Monthly soft budget. [categoryId] null = overall spending budget.
class Budget {
  final String id;
  final String? categoryId;
  final double monthlyLimit;

  const Budget({required this.id, this.categoryId, required this.monthlyLimit});

  factory Budget.fromJson(Map<String, dynamic> j) => Budget(
        id: j['id'] as String,
        categoryId: j['categoryId'] as String?,
        monthlyLimit: (j['monthlyLimit'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'categoryId': categoryId, 'monthlyLimit': monthlyLimit};
}

/// Raw message from any ingestion path (Android SMS, paste, share sheet, …).
class IncomingMessage {
  final String sender;
  final String body;
  final DateTime receivedAt;
  final TxnSource source;

  const IncomingMessage({
    required this.sender,
    required this.body,
    required this.receivedAt,
    required this.source,
  });
}

/// A whitelisted-sender SMS that no template could parse.
class ReviewItem {
  final String id;
  final String sender;
  final String body;
  final DateTime receivedAt;
  final TxnSource source;
  final String fingerprint;

  const ReviewItem({
    required this.id,
    required this.sender,
    required this.body,
    required this.receivedAt,
    required this.source,
    required this.fingerprint,
  });

  factory ReviewItem.fromJson(Map<String, dynamic> j) => ReviewItem(
        id: j['id'] as String,
        sender: j['sender'] as String,
        body: j['body'] as String,
        receivedAt: DateTime.parse(j['receivedAt'] as String),
        source: TxnSource.values.byName((j['source'] as String?) ?? 'paste'),
        fingerprint: j['fingerprint'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sender': sender,
        'body': body,
        'receivedAt': receivedAt.toIso8601String(),
        'source': source.name,
        'fingerprint': fingerprint,
      };

  /// '?' marks an unknown sender (pasted/shared text); re-parse it against
  /// all templates, exactly like the original paste.
  IncomingMessage toMessage() => IncomingMessage(
      sender: sender == '?' ? '' : sender,
      body: body,
      receivedAt: receivedAt,
      source: source);
}
