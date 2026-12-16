import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/app/data/translations.dart';

/// Every static `'key'.tr` in lib/ must exist in both English and Amharic,
/// and both maps must have the same key set.
void main() {
  test('en and am have identical keys', () {
    final en = AppTranslations.en.keys.toSet();
    final am = AppTranslations.am.keys.toSet();
    expect(en.difference(am), isEmpty, reason: 'missing in am');
    expect(am.difference(en), isEmpty, reason: 'missing in en');
  });

  test('all literal keys used in lib/ are translated', () {
    final re = RegExp(r"'([a-z0-9_]+)'\.tr(?:Params)?\b");
    final used = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      for (final m in re.allMatches(f.readAsStringSync())) {
        used.add(m.group(1)!);
      }
    }
    final missing = used.difference(AppTranslations.en.keys.toSet());
    expect(missing, isEmpty, reason: missing.join(', '));
  });
}
