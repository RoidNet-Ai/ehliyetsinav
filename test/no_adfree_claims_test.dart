import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Store policy: the app must not promise an ad-free experience.
final _claims = RegExp(
  r'remove ads|ad-free|ad free|without ads|no ads|hide the banner|no interruptions|'
  r'reklams[ıi]z|reklamlar[ıi] kald[ıi]r|kesintisiz|'
  r'sem an[uú]ncios|sin anuncios|werbefrei|ohne werbung|'
  r'بدون إعلانات|إزالة الإعلانات|بلا إعلانات|بدون مقاطعات|دون انقطاع|'
  r'विज्ञापन[- ]मुक्त|विज्ञापन हटा|बिना विज्ञापन|'
  r'اشتہارات ہٹائیں|بغیر اشتہارات|بلا خلل',
  caseSensitive: false,
);

void main() {
  test('no ad-free claims in code, strings, listing or README', () {
    final files = <File>[
      ...Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart') || f.path.endsWith('.arb')),
      ...Directory('fastlane')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.txt')),
      File('README.md'),
    ];
    final hits = <String>[];
    for (final f in files) {
      final t = f.readAsStringSync();
      for (final m in _claims.allMatches(t)) {
        hits.add('${f.path}: ${m.group(0)}');
      }
    }
    expect(hits, isEmpty);
  });
}
