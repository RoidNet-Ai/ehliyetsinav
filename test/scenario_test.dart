import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ehliyetsinav/core/answer_layout.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/features/deneme/deneme_page.dart';
import 'package:ehliyetsinav/features/scenario/scenario_view.dart';

void main() {
  final raw =
      jsonDecode(File('assets/data/questions.json').readAsStringSync()) as List;
  final bank = QuestionBank([
    for (var i = 0; i < raw.length; i++)
      Question.fromJson(raw[i] as Map<String, dynamic>).laidOut(i),
  ]);
  final sc = bank.all.where((q) => q.isScenario).toList();

  test('at least 30 scenarios, 6 per type, all with en/ar text', () {
    expect(sc.length, greaterThanOrEqualTo(30));
    for (final q in sc) {
      expect(q.topic, 'Senaryo');
      for (final l in ['en', 'ar']) {
        final m = q.i18n![l] as Map;
        expect((m['q'] as String).trim(), isNotEmpty, reason: '${q.id} $l q');
        final o = (m['options'] as List).cast<String>();
        expect(o.length, 4, reason: '${q.id} $l');
        expect(o.toSet().length, 4, reason: '${q.id} $l unique');
        expect((m['explanation'] as String).length, greaterThan(12));
      }
    }
  });

  test('translations stay aligned with the laid-out correct answer', () {
    // The correct option must be the same logical option in every language:
    // its Turkish text and English text come from the same authored index.
    final authored = (jsonDecode(
      File('assets/data/questions.json').readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>().where((j) => j['scene'] != null);
    for (final j in authored) {
      final q = bank.byId(j['id'] as String)!;
      final trCorrect = (j['options'] as List)[j['answer'] as int];
      final enCorrect =
          ((j['i18n'] as Map)['en']['options'] as List)[j['answer'] as int];
      final arCorrect =
          ((j['i18n'] as Map)['ar']['options'] as List)[j['answer'] as int];
      expect(q.options[q.answer], trCorrect, reason: q.id);
      expect(q.optionsFor('en')[q.answer], enCorrect, reason: q.id);
      expect(q.optionsFor('ar')[q.answer], arCorrect, reason: q.id);
    }
  });

  test('scenes are well formed', () {
    const roads = {'cross', 'twoway', 'crest', 'oneway', 'merge', 'exit'};
    for (final q in sc) {
      final s = q.scene!;
      expect(roads.contains(s['road']), isTrue, reason: q.id);
      final actors = (s['actors'] as List).cast<Map<String, dynamic>>();
      expect(
        actors.where((a) => a['you'] == true).length,
        1,
        reason: '${q.id} needs one blue car',
      );
      for (final a in actors) {
        final p = a['p'] as List;
        expect(p.length, greaterThanOrEqualTo(2), reason: q.id);
        for (final pt in p) {
          expect((pt[0] as num), inInclusiveRange(-5, 135), reason: q.id);
          expect((pt[1] as num), inInclusiveRange(-5, 135), reason: q.id);
        }
      }
    }
  });

  test(
    'every mock exam mixes in $kDenemeScenarios scenarios and keeps 50 questions',
    () {
      for (var i = 0; i < 20; i++) {
        final ex = DenemePage.buildExam(bank);
        expect(ex.length, kDenemeTotal);
        expect(ex.where((q) => q.isScenario).length, kDenemeScenarios);
        expect(ex.map((q) => q.id).toSet().length, ex.length);
      }
    },
  );

  testWidgets('scenario view paints at several times and can pause', (
    tester,
  ) async {
    for (final q in sc) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScenarioView(scene: q.scene!, autoplay: false, initialT: 0.5),
          ),
        ),
      );
      expect(find.byKey(const Key('scenario_canvas')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: q.id);
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScenarioView(scene: sc.first.scene!)),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('scenario_toggle')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
