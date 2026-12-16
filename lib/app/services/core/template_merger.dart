import '../../models/sms_template.dart';

/// A remote update to a template the user has customized. Surfaced in the UI
/// instead of silently overwriting the user's rules.
class TemplateConflict {
  final SmsTemplate userTemplate;
  final SmsTemplate upstream;
  const TemplateConflict(this.userTemplate, this.upstream);
}

class MergeResult {
  final List<SmsTemplate> effective;
  final List<TemplateConflict> conflicts;
  const MergeResult(this.effective, this.conflicts);
}

/// Pure merge of bundled + remote (OTA) + user templates.
///
/// Rules:
///  * remote replaces bundled with the same id when its version is >= bundled
///    (so an app update with newer bundled templates beats a stale cache);
///  * user templates always win; a user template with `overridesId` hides the
///    upstream template it was customized from;
///  * if upstream moved past the version the user forked from, a conflict is
///    reported so the user can choose "keep mine" or "use updated".
class TemplateMerger {
  static MergeResult merge({
    required List<SmsTemplate> bundled,
    required List<SmsTemplate> remote,
    required List<SmsTemplate> user,
  }) {
    final upstream = <String, SmsTemplate>{for (final b in bundled) b.id: b};
    for (final r in remote) {
      final existing = upstream[r.id];
      if (existing == null || r.version >= existing.version) {
        upstream[r.id] = r;
      }
    }

    final effective = Map<String, SmsTemplate>.of(upstream);
    final conflicts = <TemplateConflict>[];
    for (final u in user) {
      final base = u.overridesId;
      if (base != null) {
        effective.remove(base);
        final up = upstream[base];
        if (up != null && up.version > (u.baseVersion ?? 0)) {
          conflicts.add(TemplateConflict(u, up));
        }
      }
      effective[u.id] = u;
    }
    return MergeResult(effective.values.toList(), conflicts);
  }
}
