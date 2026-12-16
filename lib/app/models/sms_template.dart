/// Where a template came from. Precedence when ids collide: user > remote > bundled.
enum TemplateOrigin { bundled, remote, user }

/// Template type resolution: fixed debit/credit, or keyword-based "auto".
enum TemplateKind { debit, credit, auto }

/// A single SMS parsing rule. Shared verbatim by Android and iOS.
///
/// Field regexes extract capture group 1 (or the whole match when there is no
/// group). Dart RegExp does not support inline flags like `(?i)`, so case
/// sensitivity is a template-level boolean.
class SmsTemplate {
  final String id;
  final int version;
  final String provider;
  final String providerName;

  /// `bank` or `mobile_money`.
  final String accountKind;

  /// `en` or `am`.
  final String language;

  /// Sender names / shortcodes / numbers this template applies to.
  /// Empty = any whitelisted sender (generic fallback templates).
  final List<String> senders;

  /// Gate regex: the template is only tried when this matches the body.
  final String match;
  final TemplateKind kind;
  final List<String> debitKeywords;
  final List<String> creditKeywords;

  /// amount (required), balance, reference, counterparty, account, currency.
  final Map<String, String> fields;
  final String currency;
  final int priority;
  final bool caseInsensitive;

  /// Words that hint this movement is an internal transfer (e.g. "telebirr"
  /// inside a bank debit).
  final List<String> transferKeywords;
  final bool enabledByDefault;

  /// Example SMS. When present, validation requires the template to parse it.
  final String? sample;

  final TemplateOrigin origin;

  /// For user templates customized from a bundled/remote one.
  final String? overridesId;

  /// Version of the template the user forked from (detects upstream updates).
  final int? baseVersion;

  const SmsTemplate({
    required this.id,
    required this.version,
    required this.provider,
    required this.providerName,
    required this.accountKind,
    required this.language,
    required this.senders,
    required this.match,
    required this.kind,
    this.debitKeywords = const [],
    this.creditKeywords = const [],
    required this.fields,
    this.currency = 'ETB',
    this.priority = 10,
    this.caseInsensitive = true,
    this.transferKeywords = const [],
    this.enabledByDefault = true,
    this.sample,
    this.origin = TemplateOrigin.bundled,
    this.overridesId,
    this.baseVersion,
  });

  static List<String> _strings(dynamic v) =>
      v is List ? v.map((e) => e.toString()).toList() : const <String>[];

  factory SmsTemplate.fromJson(Map<String, dynamic> j,
      {TemplateOrigin? origin}) {
    return SmsTemplate(
      id: j['id'] as String,
      version: (j['version'] as num?)?.toInt() ?? 1,
      provider: j['provider'] as String,
      providerName: (j['providerName'] as String?) ?? j['provider'] as String,
      accountKind: (j['accountKind'] as String?) ?? 'bank',
      language: (j['language'] as String?) ?? 'en',
      senders: _strings(j['senders']),
      match: j['match'] as String,
      kind: TemplateKind.values.byName((j['type'] as String?) ?? 'auto'),
      debitKeywords: _strings(j['debitKeywords']),
      creditKeywords: _strings(j['creditKeywords']),
      fields: (j['fields'] as Map).map((k, v) => MapEntry('$k', '$v')),
      currency: (j['currency'] as String?) ?? 'ETB',
      priority: (j['priority'] as num?)?.toInt() ?? 10,
      caseInsensitive: (j['caseInsensitive'] as bool?) ?? true,
      transferKeywords: _strings(j['transferKeywords']),
      enabledByDefault: (j['enabledByDefault'] as bool?) ?? true,
      sample: j['sample'] as String?,
      origin: origin ??
          TemplateOrigin.values
              .byName((j['origin'] as String?) ?? TemplateOrigin.bundled.name),
      overridesId: j['overridesId'] as String?,
      baseVersion: (j['baseVersion'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'version': version,
        'provider': provider,
        'providerName': providerName,
        'accountKind': accountKind,
        'language': language,
        'senders': senders,
        'match': match,
        'type': kind.name,
        'debitKeywords': debitKeywords,
        'creditKeywords': creditKeywords,
        'fields': fields,
        'currency': currency,
        'priority': priority,
        'caseInsensitive': caseInsensitive,
        'transferKeywords': transferKeywords,
        'enabledByDefault': enabledByDefault,
        if (sample != null) 'sample': sample,
        'origin': origin.name,
        if (overridesId != null) 'overridesId': overridesId,
        if (baseVersion != null) 'baseVersion': baseVersion,
      };

  SmsTemplate copyWith({
    String? id,
    int? version,
    String? provider,
    String? providerName,
    String? accountKind,
    String? language,
    List<String>? senders,
    String? match,
    TemplateKind? kind,
    List<String>? debitKeywords,
    List<String>? creditKeywords,
    Map<String, String>? fields,
    String? currency,
    int? priority,
    bool? caseInsensitive,
    List<String>? transferKeywords,
    String? sample,
    TemplateOrigin? origin,
    String? overridesId,
    int? baseVersion,
  }) =>
      SmsTemplate(
        id: id ?? this.id,
        version: version ?? this.version,
        provider: provider ?? this.provider,
        providerName: providerName ?? this.providerName,
        accountKind: accountKind ?? this.accountKind,
        language: language ?? this.language,
        senders: senders ?? this.senders,
        match: match ?? this.match,
        kind: kind ?? this.kind,
        debitKeywords: debitKeywords ?? this.debitKeywords,
        creditKeywords: creditKeywords ?? this.creditKeywords,
        fields: fields ?? this.fields,
        currency: currency ?? this.currency,
        priority: priority ?? this.priority,
        caseInsensitive: caseInsensitive ?? this.caseInsensitive,
        transferKeywords: transferKeywords ?? this.transferKeywords,
        enabledByDefault: enabledByDefault,
        sample: sample ?? this.sample,
        origin: origin ?? this.origin,
        overridesId: overridesId ?? this.overridesId,
        baseVersion: baseVersion ?? this.baseVersion,
      );
}
