import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../data/app_config.dart';
import '../../models/sms_template.dart';
import '../../models/transaction.dart';

/// Structured result of parsing one SMS with one template.
class ParsedSms {
  final SmsTemplate template;
  final TxnType type;
  final double amount;
  final String currency;
  final double? balance;
  final String? reference;
  final String? counterparty;
  final String? accountMask;
  final bool transferHint;

  const ParsedSms({
    required this.template,
    required this.type,
    required this.amount,
    required this.currency,
    this.balance,
    this.reference,
    this.counterparty,
    this.accountMask,
    this.transferHint = false,
  });

  /// Provider + the account number's trailing digits ("1*****6789" and
  /// "1000****6789" are the same CBE account: cbe:6789). Messages that carry
  /// no account number map to provider:main.
  String get accountId => accountIdFor(template.provider, accountMask);

  static String accountIdFor(String provider, String? mask) =>
      '$provider:${accountTail(mask) ?? 'main'}';

  /// Last run of digits in a masked account number (at most 4), or null.
  static String? accountTail(String? mask) {
    if (mask == null) return null;
    final m = RegExp(r'(\d{2,})\D*$').firstMatch(mask);
    if (m == null) return null;
    final d = m.group(1)!;
    return d.length > 4 ? d.substring(d.length - 4) : d;
  }
}

/// Pure, platform-independent SMS parsing engine (identical on Android & iOS).
class TemplateEngine {
  static const _birr = {'ETB', 'BIRR', 'BR', 'ብር'};

  /// An amount in a foreign currency ("USD 40.00"): such SMS are skipped
  /// even by templates that don't capture the currency.
  static final _foreignAmount = RegExp(
      r'\b(?:USD|EUR|GBP|KES|AED|SAR|CNY|CAD)\s*[\d,]+(?:\.\d+)?',
      caseSensitive: false);
  final Map<String, RegExp?> _cache = {};

  /// Normalizes a sender address for comparisons: "CBE-Bank" == "cbebank";
  /// phone numbers compare on their last 9 digits (+2519… == 09…).
  static String normalizeSender(String s) {
    final lower = s.toLowerCase().trim();
    final digits = lower.replaceAll(RegExp(r'[^0-9]'), '');
    final isPhone = RegExp(r'^\+?[0-9 ()-]+$').hasMatch(lower);
    if (isPhone && digits.length >= 9) {
      return digits.substring(digits.length - 9);
    }
    return lower.replaceAll(RegExp(r'[^a-z0-9ሀ-፿]'), '');
  }

  static bool sendersEqual(String a, String b) =>
      normalizeSender(a) == normalizeSender(b);

  /// Stable fingerprint for duplicate prevention: same sender + same body
  /// (whitespace/case-insensitive) is the same SMS regardless of ingestion path.
  static String fingerprint(String sender, String body) {
    final norm =
        '${normalizeSender(sender)}|${body.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim()}';
    return sha1.convert(utf8.encode(norm)).toString();
  }

  /// "ETB 1,234.50" -> 1234.5. Returns null for non-positive / garbage input.
  static double? parseAmount(String? raw) {
    if (raw == null) return null;
    var s = raw.replaceAll(RegExp(r'[^0-9.,]'), '');
    if (s.isEmpty) return null;
    // "1.234,56" (European) -> treat last separator as decimal if it is a comma
    // followed by exactly 2 digits and dots appear before it.
    if (RegExp(r'\.\d{3},\d{1,2}$').hasMatch(s)) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else {
      s = s.replaceAll(',', '');
    }
    // Strip trailing sentence period: "100.00." -> "100.00"
    while (s.endsWith('.')) {
      s = s.substring(0, s.length - 1);
    }
    final v = double.tryParse(s);
    return (v == null || v.isNaN || v.isInfinite || v < 0) ? null : v;
  }

  RegExp? compile(String pattern, {bool caseInsensitive = true}) {
    final key = '${caseInsensitive ? 'i' : 's'}::$pattern';
    return _cache.putIfAbsent(key, () {
      if (pattern.length > AppConfig.maxRegexLength) return null;
      try {
        return RegExp(pattern,
            caseSensitive: !caseInsensitive, unicode: true, multiLine: true);
      } catch (_) {
        return null;
      }
    });
  }

  void clearCache() => _cache.clear();

  String? extract(SmsTemplate t, String field, String body) {
    final p = t.fields[field];
    if (p == null || p.isEmpty) return null;
    final re = compile(p, caseInsensitive: t.caseInsensitive);
    final m = re?.firstMatch(body);
    if (m == null) return null;
    final v = (m.groupCount >= 1 ? m.group(1) : m.group(0))?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  TxnType? _resolveType(SmsTemplate t, String body) {
    switch (t.kind) {
      case TemplateKind.debit:
        return TxnType.debit;
      case TemplateKind.credit:
        return TxnType.credit;
      case TemplateKind.auto:
        final b = t.caseInsensitive ? body.toLowerCase() : body;
        int first(List<String> kws) {
          var best = -1;
          for (final k in kws) {
            final i = b.indexOf(t.caseInsensitive ? k.toLowerCase() : k);
            if (i >= 0 && (best < 0 || i < best)) best = i;
          }
          return best;
        }

        final d = first(t.debitKeywords), c = first(t.creditKeywords);
        if (d < 0 && c < 0) return null;
        if (c < 0) return TxnType.debit;
        if (d < 0) return TxnType.credit;
        return d <= c ? TxnType.debit : TxnType.credit;
    }
  }

  bool templateAppliesToSender(SmsTemplate t, String? sender) {
    if (sender == null || sender.isEmpty || t.senders.isEmpty) return true;
    return t.senders.any((s) => sendersEqual(s, sender));
  }

  /// Parses [body] with a single template, or returns null.
  ParsedSms? parseWith(SmsTemplate t, String body) {
    if (body.length > AppConfig.maxSmsLength) return null;
    final gate = compile(t.match, caseInsensitive: t.caseInsensitive);
    if (gate == null || !gate.hasMatch(body)) return null;
    final amount = parseAmount(extract(t, 'amount', body));
    if (amount == null || amount == 0) return null;
    final type = _resolveType(t, body);
    if (type == null) return null;
    final lower = body.toLowerCase();
    // Mezgeb tracks Ethiopian birr only: an SMS in another currency is left
    // unparsed rather than recorded with a wrong amount.
    final cur = extract(t, 'currency', body)?.toUpperCase();
    if (cur != null && !_birr.contains(cur)) return null;
    return ParsedSms(
      template: t,
      type: type,
      amount: amount,
      currency: AppConfig.currency,
      balance: parseAmount(extract(t, 'balance', body)),
      reference: extract(t, 'reference', body),
      counterparty: _cleanCounterparty(extract(t, 'counterparty', body)),
      accountMask: extract(t, 'account', body),
      transferHint:
          t.transferKeywords.any((k) => lower.contains(k.toLowerCase())),
    );
  }

  /// Tries every applicable template (highest priority first).
  /// When [sender] is null (paste / share with unknown sender) all templates
  /// are tried, which is what powers the iOS parity flow.
  ParsedSms? parse(String? sender, String body, List<SmsTemplate> templates) {
    if (_foreignAmount.hasMatch(body)) return null;
    final candidates = templates
        .where((t) => templateAppliesToSender(t, sender))
        .toList()
      // Sender-specific templates outrank generic ones at equal priority.
      ..sort((a, b) {
        final p = b.priority.compareTo(a.priority);
        if (p != 0) return p;
        return (b.senders.isEmpty ? 0 : 1).compareTo(a.senders.isEmpty ? 0 : 1);
      });
    for (final t in candidates) {
      final r = parseWith(t, body);
      if (r != null) return r;
    }
    return null;
  }

  static String? _cleanCounterparty(String? s) {
    if (s == null) return null;
    final v = s.replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'[.,;:]+$'), '').trim();
    return v.isEmpty ? null : v;
  }
}
