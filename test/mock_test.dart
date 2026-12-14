import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ehliyetsinav/core/answer_layout.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/features/deneme/deneme_page.dart';

void main() {
  final raw =
      jsonDecode(File('assets/data/questions.json').readAsStringSync()) as List;
  final bank = QuestionBank([
    for (var i = 0; i < raw.length; i++)
      Question.fromJson(raw[i] as Map<String, dynamic>).laidOut(i),
  ]);

  test(
    'numbered mocks are repeatable and each is a valid 50-question exam',
    () {
      final seen = <String>{};
      for (var m = 1; m <= kNumberedMocks; m++) {
        final a = DenemePage.buildExam(bank, seed: m).map((q) => q.id).toList();
        final b = DenemePage.buildExam(bank, seed: m).map((q) => q.id).toList();
        expect(a, b, reason: 'mock $m must be repeatable');
        expect(a.length, kDenemeTotal);
        expect(a.toSet().length, a.length);
        final qs = DenemePage.buildExam(bank, seed: m);
        expect(qs.where((q) => q.isScenario).length, kDenemeScenarios);
        for (final e in kDenemeCounts.entries) {
          expect(
            qs.where((q) => q.subject == e.key).length,
            e.value,
            reason: 'mock $m ${e.key}',
          );
        }
        seen.add(a.join(','));
      }
      expect(seen.length, kNumberedMocks, reason: 'mocks must differ');
    },
  );

  test('mock number survives save/load and best score is per mock', () {
    final r = DenemeResult(
      date: DateTime(2026, 11, 29),
      correct: 40,
      wrong: 5,
      blank: 5,
      mock: 7,
    );
    final back = DenemeResult.fromJson(
      jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>,
    );
    expect(back.mock, 7);
    final old = DenemeResult.fromJson({
      'date': '2026-11-01T00:00:00.000',
      'd': 30,
      'y': 10,
      'b': 10,
    });
    expect(old.mock, isNull);
    final all = [
      r,
      DenemeResult(
        date: DateTime(2026, 11, 30),
        correct: 30,
        wrong: 10,
        blank: 10,
        mock: 7,
      ),
      old,
    ];
    expect(DenemePage.bestOf(all, 7), 80);
    expect(DenemePage.bestOf(all, 8), isNull);
  });
}
