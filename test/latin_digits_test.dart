// Guard: the Arabic interface uses Latin digits, like every other language.
//
// The owner's rule (2026-12-15) is one convention for the whole fleet: 0-9 in
// every language, Arabic included, never Arabic-Indic digits. This checks the
// Arabic table, which is where a translation can quietly carry ٦٠ into a
// sentence that already sits beside a runtime number drawn as 60.
import 'package:flutter_test/flutter_test.dart';

import 'package:ehliyetsinav/core/l10n/strings.dart';

final _arabicIndic = RegExp(r'[\u0660-\u0669]');

void main() {
  test('no Arabic string carries an Arabic-Indic digit', () {
    final offenders = <String>[];
    for (final entry in [...kAr.entries, ...kArFmt.entries]) {
      if (_arabicIndic.hasMatch(entry.value)) {
        offenders.add('${entry.key}: ${entry.value}');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'Arabic text uses Latin digits like every other language:\n'
          '${offenders.join('\n')}',
    );
  });
}
