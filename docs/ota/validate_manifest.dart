// CI check for the templates Git repo. Run from the Ledgerly app checkout:
//   dart run docs/ota/validate_manifest.dart path/to/manifest.json
// Exits non-zero if the app would reject the manifest or skip any template.
import 'dart:convert';
import 'dart:io';

import 'package:ledgerly/app/services/core/template_validator.dart';

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run docs/ota/validate_manifest.dart <manifest.json>');
    exit(64);
  }
  final v = TemplateValidator.validateManifest(
      jsonDecode(File(args.first).readAsStringSync()));
  if (!v.ok) {
    stderr.writeln('REJECTED: ${v.fatal}');
    exit(1);
  }
  for (final i in v.issues) {
    stderr.writeln('SKIPPED $i');
  }
  stdout.writeln('manifestVersion ${v.manifestVersion}: ${v.templates.length} valid templates');
  exit(v.issues.isEmpty ? 0 : 1);
}
