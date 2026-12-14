// The completeness guard, shared from roidnet_qa_guards: every locale carries
// every key the source language has. Turkish is the source language here; the
// exam questions stay Turkish by design and live outside this table.
import 'package:flutter_test/flutter_test.dart';
import 'package:roidnet_qa_guards/string_table.dart';

import 'package:ehliyetsinav/core/l10n/strings.dart';

void main() {
  final tables = {'tr': kTr, 'ar': kAr, 'en': kEn};

  test('every locale carries every Turkish key', () {
    final missing = missingKeysByLocale(tables, reference: 'tr');
    expect(missing, isEmpty, reason: describeGaps(missing));
  });

  test('no locale holds a blank value', () {
    final blank = blankValuesByLocale(tables);
    expect(blank, isEmpty, reason: describeGaps(blank));
  });

  test('the formatted tables cover the same keys as their plain tables', () {
    final missing = missingKeysByLocale({
      'tr': kTrFmt,
      'ar': kArFmt,
      'en': kEnFmt,
    }, reference: 'tr');
    expect(missing, isEmpty, reason: describeGaps(missing));
  });
}
