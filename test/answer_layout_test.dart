import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ehliyetsinav/core/answer_layout.dart';
import 'package:ehliyetsinav/core/models/question.dart';

void main() {
  final raw = File('assets/data/questions.json').readAsStringSync();
  final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  final bank = [
    for (var i = 0; i < list.length; i++) Question.fromJson(list[i]).laidOut(i),
  ];

  test('layout keeps correct option and explanation pairing', () {
    for (var k = 0; k < list.length; k++) {
      final q = Question.fromJson(list[k]);
      final laid = bank[k];
      expect(laid.options[laid.answer], q.options[q.answer], reason: q.id);
      for (var c = 0; c < q.options.length; c++) {
        final j = laid.options.indexOf(q.options[c]);
        expect(j, isNonNegative, reason: '${q.id} option $c');
        expect(
          laid.optionExplanations[j],
          q.optionExplanations[c],
          reason: '${q.id} optionExpl $c',
        );
        if (isLockedChoice(q.options[c])) {
          expect(laid.options[c], q.options[c], reason: 'locked ${q.id}');
        }
      }
    }
  });

  test('correct-answer slots are evenly distributed', () {
    final counts = <int, int>{};
    for (final q in bank) {
      counts[q.answer] = (counts[q.answer] ?? 0) + 1;
    }
    final expected = bank.length / 4;
    for (var slot = 0; slot < 4; slot++) {
      final c = counts[slot] ?? 0;
      expect(
        c,
        greaterThan(expected * 0.5),
        reason: 'slot $slot starved: $counts',
      );
      expect(
        c,
        lessThan(expected * 1.5 + 2),
        reason: 'slot $slot overloaded: $counts',
      );
    }
  });
}
