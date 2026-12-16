import '../../data/app_config.dart';
import '../../models/sms_template.dart';
import 'template_engine.dart';

class TemplateIssue {
  final String? templateId;
  final String message;
  const TemplateIssue(this.templateId, this.message);
  @override
  String toString() => templateId == null ? message : '$templateId: $message';
}

class ManifestValidation {
  /// Non-null when the whole manifest must be rejected.
  final String? fatal;
  final int manifestVersion;
  final List<SmsTemplate> templates;
  final List<TemplateIssue> issues;

  const ManifestValidation({
    this.fatal,
    this.manifestVersion = 0,
    this.templates = const [],
    this.issues = const [],
  });

  bool get ok => fatal == null;
}

/// Validates OTA manifests (and user-authored templates) so a malformed
/// remote edit can never crash or poison the parser. Invalid individual
/// templates are dropped and reported; structural/version problems reject
/// the whole manifest so the cached/bundled set stays in effect.
class TemplateValidator {
  static final _idRe = RegExp(r'^[a-z0-9][a-z0-9_\-]{2,63}$');
  static const _knownFields = {
    'amount', 'balance', 'reference', 'counterparty', 'account', 'currency'
  };

  /// Compares dotted versions: returns <0, 0, >0.
  static int compareVersions(String a, String b) {
    List<int> parts(String v) => v
        .split('+')
        .first
        .split('.')
        .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
    final x = parts(a), y = parts(b);
    for (var i = 0; i < 3; i++) {
      final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
      if (d != 0) return d;
    }
    return 0;
  }

  static ManifestValidation validateManifest(
    Object? json, {
    String appVersion = AppConfig.appVersion,
    int supportedSchema = AppConfig.supportedTemplateSchema,
    TemplateOrigin origin = TemplateOrigin.remote,
  }) {
    if (json is! Map) {
      return const ManifestValidation(fatal: 'Manifest is not a JSON object');
    }
    final schema = json['schemaVersion'];
    if (schema is! int) {
      return const ManifestValidation(fatal: 'schemaVersion missing');
    }
    if (schema > supportedSchema) {
      return ManifestValidation(
          fatal:
              'schemaVersion $schema is newer than supported ($supportedSchema); update the app');
    }
    final mv = json['manifestVersion'];
    if (mv is! int || mv < 0) {
      return const ManifestValidation(fatal: 'manifestVersion missing');
    }
    final minApp = json['minAppVersion'];
    if (minApp is String && compareVersions(appVersion, minApp) < 0) {
      return ManifestValidation(
          fatal: 'Requires app $minApp (installed $appVersion)');
    }
    final maxApp = json['maxAppVersion'];
    if (maxApp is String && compareVersions(appVersion, maxApp) > 0) {
      return ManifestValidation(
          fatal: 'Manifest targets apps up to $maxApp only');
    }
    final list = json['templates'];
    if (list is! List) {
      return const ManifestValidation(fatal: 'templates must be a list');
    }
    if (list.length > AppConfig.maxRemoteTemplates) {
      return const ManifestValidation(fatal: 'Too many templates');
    }

    final engine = TemplateEngine();
    final out = <SmsTemplate>[];
    final issues = <TemplateIssue>[];
    final seen = <String>{};
    for (final raw in list) {
      final res = validateTemplate(raw, engine: engine, origin: origin);
      if (res.template == null) {
        issues.addAll(res.issues);
        continue;
      }
      final t = res.template!;
      // Per-template app gating lets one manifest serve several app versions.
      final tMin = raw is Map ? raw['minAppVersion'] : null;
      if (tMin is String && compareVersions(appVersion, tMin) < 0) {
        issues.add(TemplateIssue(t.id, 'needs app $tMin; skipped'));
        continue;
      }
      if (!seen.add(t.id)) {
        issues.add(TemplateIssue(t.id, 'duplicate id; skipped'));
        continue;
      }
      out.add(t);
    }
    if (out.isEmpty && list.isNotEmpty) {
      return ManifestValidation(
          fatal: 'No valid templates in manifest', issues: issues);
    }
    return ManifestValidation(
        manifestVersion: mv, templates: out, issues: issues);
  }

  static ({SmsTemplate? template, List<TemplateIssue> issues})
      validateTemplate(Object? raw,
          {TemplateEngine? engine,
          TemplateOrigin origin = TemplateOrigin.remote}) {
    engine ??= TemplateEngine();
    final issues = <TemplateIssue>[];
    if (raw is! Map) {
      return (
        template: null,
        issues: [const TemplateIssue(null, 'template is not an object')]
      );
    }
    final id = raw['id'];
    final tid = id is String ? id : null;
    void err(String m) => issues.add(TemplateIssue(tid, m));

    if (tid == null || !_idRe.hasMatch(tid)) err('invalid id');
    for (final k in ['provider', 'match']) {
      if (raw[k] is! String || (raw[k] as String).trim().isEmpty) {
        err('missing $k');
      }
    }
    final type = raw['type'] ?? 'auto';
    if (type is! String || !TemplateKind.values.any((e) => e.name == type)) {
      err('type must be debit, credit or auto');
    }
    if (raw['version'] != null && (raw['version'] is! int || raw['version'] < 1)) {
      err('version must be a positive integer');
    }
    for (final k in ['senders', 'debitKeywords', 'creditKeywords', 'transferKeywords']) {
      final v = raw[k];
      if (v != null && (v is! List || v.any((e) => e is! String))) {
        err('$k must be a list of strings');
      }
    }
    if (type == 'auto') {
      final d = raw['debitKeywords'], c = raw['creditKeywords'];
      if ((d is! List || d.isEmpty) && (c is! List || c.isEmpty)) {
        err('auto templates need debitKeywords or creditKeywords');
      }
    }
    final fields = raw['fields'];
    if (fields is! Map || fields['amount'] is! String) {
      err('fields.amount is required');
    }
    if (raw['caseInsensitive'] != null && raw['caseInsensitive'] is! bool) {
      err('caseInsensitive must be boolean');
    }
    final ci = raw['caseInsensitive'] is bool ? raw['caseInsensitive'] as bool : true;

    void checkRegex(String name, Object? p) {
      if (p is! String || p.isEmpty) {
        err('$name must be a non-empty string');
        return;
      }
      if (p.length > AppConfig.maxRegexLength) {
        err('$name regex too long');
        return;
      }
      if (p.contains('(?i)') || p.contains('(?s)') || p.contains('(?m)')) {
        err('$name uses inline flags; use caseInsensitive instead');
        return;
      }
      if (_looksCatastrophic(p)) {
        err('$name has nested quantifiers (catastrophic backtracking risk)');
        return;
      }
      try {
        RegExp(p, caseSensitive: !ci, unicode: true);
      } catch (e) {
        err('$name regex does not compile');
      }
    }

    if (raw['match'] is String) checkRegex('match', raw['match']);
    if (fields is Map) {
      fields.forEach((k, v) {
        if (!_knownFields.contains(k)) {
          err('unknown field "$k"');
        } else {
          checkRegex('fields.$k', v);
        }
      });
    }
    if (issues.isNotEmpty) return (template: null, issues: issues);

    final SmsTemplate t;
    try {
      t = SmsTemplate.fromJson(Map<String, dynamic>.from(raw), origin: origin);
    } catch (e) {
      return (template: null, issues: [TemplateIssue(tid, 'malformed: $e')]);
    }
    final sample = t.sample;
    if (sample != null && sample.isNotEmpty && engine.parseWith(t, sample) == null) {
      return (
        template: null,
        issues: [TemplateIssue(tid, 'does not parse its own sample')]
      );
    }
    return (template: t, issues: const <TemplateIssue>[]);
  }

  /// Rejects the classic ReDoS shapes: (a+)+, (a*)*, (a+)*, (.*)+ …
  static bool _looksCatastrophic(String p) =>
      RegExp(r'\([^()]*[+*][^()]*\)[+*{]').hasMatch(p);
}
