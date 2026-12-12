import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ehliyetsinav/core/config/app_config.dart';
import 'package:ehliyetsinav/core/free_tier.dart';
import 'package:ehliyetsinav/core/models/question.dart';

void main() {
  test('free tier is 35% of a section, rounded, capped at 100 per section',
      () {
    expect(AppConfig.freeCountForSection(1000), 100);
    expect(AppConfig.freeCountForSection(404), 100);
    expect(AppConfig.freeCountForSection(195), 68);
    expect(AppConfig.freeCountForSection(140), 49);
    expect(AppConfig.freeCountForSection(100), 35);
    expect(AppConfig.freeCountForSection(0), 0);
  });

  group('real bank, non-pro, no store involved', () {
    final raw = File('assets/data/questions.json').readAsStringSync();
    final bank = QuestionBank((jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .map(Question.fromJson)
        .toList());

    test('per-section free counts are 100/68/49/35, 252 in total', () {
      expect(FreeTier.freeQuestions(bank, Subject.trafik).length, 100);
      expect(FreeTier.freeQuestions(bank, Subject.ilkyardim).length, 68);
      expect(FreeTier.freeQuestions(bank, Subject.aracteknigi).length, 49);
      expect(FreeTier.freeQuestions(bank, Subject.adap).length, 35);
      expect(FreeTier.freeIds(bank).length, 252);
    });

    test('first question of each section and of each topic is open', () {
      for (final s in Subject.values) {
        final free = FreeTier.freeQuestions(bank, s);
        expect(free, contains(bank.ofSubject(s).first), reason: s.key);
        for (final topic in bank.topics(s)) {
          expect(free.where((q) => q.topic == topic), isNotEmpty,
              reason: '${s.key} / $topic has nothing open');
        }
      }
    });

    test('the question after the free set stays locked, pro opens all', () {
      for (final s in Subject.values) {
        final freeIds =
            FreeTier.freeQuestions(bank, s).map((q) => q.id).toSet();
        final locked =
            bank.ofSubject(s).where((q) => !freeIds.contains(q.id)).toList();
        expect(locked, isNotEmpty, reason: s.key);
        expect(
            FreeTier.openOnly(bank, bank.ofSubject(s), isPro: false).length,
            freeIds.length,
            reason: s.key);
        expect(
            FreeTier.openOnly(bank, bank.ofSubject(s), isPro: true).length,
            bank.ofSubject(s).length,
            reason: s.key);
      }
    });
  });
}
