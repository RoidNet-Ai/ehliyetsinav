import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/features/stats/stats_page.dart';
import 'package:ehliyetsinav/features/topics/topic_list_page.dart';

class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File(key).readAsBytes());
}

Future<(ProgressStore, QuestionBank)> boot() async {
  SharedPreferences.setMockInitialValues({'onboarded': true});
  final prefs = await SharedPreferences.getInstance();
  final bank = await QuestionBank.load(_FileBundle());
  return (ProgressStore(prefs), bank);
}

/// The "r / t dogru" line drawn in the card of [topic] on the screen that is up.
String lineUnder(WidgetTester tester, String topic) {
  final card = find
      .ancestor(of: find.text(topic), matching: find.byType(Card))
      .first;
  final line = find.descendant(
    of: card,
    matching: find.textContaining('doğru'),
  );
  return tester.widget<Text>(line.first).data!;
}

void main() {
  // The two screens used to divide by different things: Istatistik printed
  // right/answered while its own bar, and the Konular row, divided by the whole
  // topic, so one topic read "14 / 14" on one screen and "14 / 16" on the other.
  testWidgets('a topic line reads the same on Istatistik and Konular', (
    tester,
  ) async {
    // Tall enough that every topic card of the subject is built, so the row this
    // test reads exists on both screens without scrolling one of them.
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final (store, bank) = (await tester.runAsync(boot))!;
    const subject = Subject.trafik;
    final topic = bank.topics(subject).first;
    final questions = bank.ofTopic(subject, topic);
    expect(
      questions.length,
      greaterThan(2),
      reason: 'the topic needs gaps for the two denominators to differ',
    );
    await tester.runAsync(() async {
      for (final q in questions.take(questions.length - 2)) {
        await store.record(q.id, true);
      }
    });
    final want = '${questions.length - 2} / ${questions.length} doğru';

    await tester.pumpWidget(
      AppScope(
        store: store,
        bank: bank,
        child: const MaterialApp(home: StatsPage()),
      ),
    );
    await tester.pump();
    final stats = lineUnder(tester, topic);

    await tester.pumpWidget(
      AppScope(
        store: store,
        bank: bank,
        child: const MaterialApp(home: TopicListPage(subject: Subject.trafik)),
      ),
    );
    await tester.pump();
    final konular = lineUnder(tester, topic);

    expect(stats, startsWith(want));
    // Konular appends the free-tier note after the same counts.
    expect(konular.split(' · ').first, stats);
  });
}
