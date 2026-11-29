import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ehliyetsinav/core/models/question.dart';

void main() {
  final raw = File('assets/data/questions.json').readAsStringSync();
  final qs = (jsonDecode(raw) as List)
      .cast<Map<String, dynamic>>()
      .map(Question.fromJson)
      .toList();

  test('bank has all four subjects with enough questions', () {
    expect(qs.where((q) => q.subject == Subject.trafik).length, greaterThanOrEqualTo(100));
    expect(qs.where((q) => q.subject == Subject.ilkyardim).length, greaterThanOrEqualTo(70));
    expect(qs.where((q) => q.subject == Subject.aracteknigi).length, greaterThanOrEqualTo(60));
    expect(qs.where((q) => q.subject == Subject.adap).length, greaterThanOrEqualTo(20));
  });

  test('every question is well formed', () {
    final ids = <String>{};
    for (final q in qs) {
      expect(ids.add(q.id), isTrue, reason: 'duplicate id ${q.id}');
      expect(q.options.length, 4, reason: q.id);
      expect(q.options.toSet().length, 4, reason: '${q.id} repeats an option');
      expect(q.answer, inInclusiveRange(0, 3), reason: q.id);
      expect(q.text.trim(), isNotEmpty, reason: q.id);
      expect(q.explanation.trim().length, greaterThan(12), reason: q.id);
    }
  });

  test('answer positions are spread (no letter dominates)', () {
    final counts = List<int>.filled(4, 0);
    for (final q in qs.where((q) => q.subject == Subject.trafik)) {
      counts[q.answer]++;
    }
    final total = counts.fold<int>(0, (a, b) => a + b);
    expect(counts.reduce((a, b) => a > b ? a : b), lessThan(total * 0.6));
  });

  test('deneme distribution can be filled from the bank', () {
    for (final s in Subject.values) {
      expect(qs.where((q) => q.subject == s).length, greaterThanOrEqualTo(6));
    }
  });
}
