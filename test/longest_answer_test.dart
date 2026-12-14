import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guard: the correct option must not be the single longest option too often,
/// or test-takers can score by picking the longest text.
void main() {
  final list = (jsonDecode(
    File('assets/data/questions.json').readAsStringSync(),
  ) as List).cast<Map<String, dynamic>>();

  bool correctStrictlyLongest(Map<String, dynamic> q) {
    final opts = (q['options'] as List).cast<String>();
    final a = q['answer'] as int;
    var maxOther = 0;
    for (var i = 0; i < opts.length; i++) {
      if (i != a && opts[i].length > maxOther) maxOther = opts[i].length;
    }
    return opts[a].length > maxOther;
  }

  test('correct option is the strictly longest in at most 45% of the bank', () {
    final n = list.where(correctStrictlyLongest).length;
    expect(
      n / list.length,
      lessThanOrEqualTo(0.45),
      reason: '$n of ${list.length} questions',
    );
  });

  test('no subject exceeds 50% correct-is-longest', () {
    final bySubject = <String, List<Map<String, dynamic>>>{};
    for (final q in list) {
      bySubject.putIfAbsent(q['subject'] as String, () => []).add(q);
    }
    bySubject.forEach((s, qs) {
      final n = qs.where(correctStrictlyLongest).length;
      expect(
        n / qs.length,
        lessThanOrEqualTo(0.5),
        reason: '$s: $n of ${qs.length}',
      );
    });
  });
}
