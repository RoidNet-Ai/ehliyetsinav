import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/l10n/strings.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';

void main() {
  late DateTime now;
  Future<ProgressStore> make() async {
    SharedPreferences.setMockInitialValues({});
    return ProgressStore(
      await SharedPreferences.getInstance(),
      clock: () => now,
    );
  }

  setUp(() => now = DateTime(2026, 11, 28, 10));

  test('records answers, accuracy and mistakes', () async {
    final s = await make();
    await s.record('a', true);
    await s.record('b', false);
    expect(s.answered, 2);
    expect(s.accuracy, 0.5);
    expect(s.mistakeIds, {'b'});
    await s.record('b', true);
    expect(s.mistakeIds, isEmpty);
    expect(s.masteredCount, 2);
  });

  test('streak counts consecutive days', () async {
    final s = await make();
    await s.record('a', true);
    now = DateTime(2026, 11, 29, 9);
    await s.record('a', true);
    expect(s.streak, 2);
    now = DateTime(2026, 12, 1, 9);
    expect(s.streak, 0);
  });

  test('deneme score: percent of correct, wrongs do not cancel', () {
    final r = DenemeResult(
      date: DateTime(2026, 11, 28),
      correct: 12,
      wrong: 4,
      blank: 4,
    );
    expect(r.net, 60);
  });

  test('state survives a restart and reset clears it', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = ProgressStore(prefs, clock: () => now);
    await a.record('x', false);
    final b = ProgressStore(prefs, clock: () => now);
    expect(b.mistakeIds, {'x'});
    await b.reset();
    expect(ProgressStore(prefs, clock: () => now).answered, 0);
  });

  test('per-subject nets and goal/reminder prefs persist', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = ProgressStore(prefs);
    await store.addDeneme(
      DenemeResult(
        date: DateTime(2026, 11, 28),
        correct: 9,
        wrong: 4,
        blank: 2,
        bySubject: {
          'trafik': [6, 4, 0],
          'ilkyardim': [3, 0, 2],
        },
      ),
    );
    expect(store.subjectNets(Subject.trafik), [60.0]);
    expect(store.subjectNets(Subject.ilkyardim), [60.0]);
    expect(store.subjectNets(Subject.adap), isEmpty);
    await store.setDailyGoal(30);
    await store.setReminder(true, 19 * 60 + 30);
    final again = ProgressStore(prefs);
    expect(again.dailyGoal, 30);
    expect(again.reminderOn, isTrue);
    expect(again.reminderMinutes, 1170);
    expect(again.denemeler.first.bySubject['trafik'], [6, 4, 0]);
  });

  test(
    'spaced review: miss is due after 1 day, then 3, 7, 14, then leaves',
    () async {
      final s = await make();
      await s.record('q', false);
      expect(s.dueIds(), isEmpty);
      now = now.add(const Duration(days: 1));
      expect(s.dueIds(), ['q']);
      await s.record('q', true);
      now = now.add(const Duration(days: 2));
      expect(s.dueIds(), isEmpty);
      now = now.add(const Duration(days: 1));
      expect(s.dueIds(), ['q']);
      await s.record('q', true);
      now = now.add(const Duration(days: 7));
      await s.record('q', true);
      now = now.add(const Duration(days: 14));
      expect(s.dueIds(), ['q']);
      await s.record('q', true);
      expect(s.dueIds(), isEmpty);
    },
  );

  test('exam date: hand-entered only, never stale', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = ProgressStore(prefs, clock: () => now);
    expect(s.examDateCustom, isFalse);
    expect(s.examDate, isNull);
    await s.setExamDate(DateTime(2026, 12, 15));
    expect(s.examDateCustom, isTrue);
    expect(
      ProgressStore(prefs, clock: () => now).examDate,
      DateTime(2026, 12, 15),
    );
    now = DateTime(2026, 12, 16, 9);
    expect(s.examDate, isNull);
    await s.resetExamDate();
    expect(s.examDate, isNull);
    expect(s.examDateCustom, isFalse);
  });

  test('session resume persists locally', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = ProgressStore(prefs, clock: () => now);
    await s.saveSession({
      'title': 'x',
      'ids': ['a', 'b'],
      'index': 1,
      'chosen': {'0': 2},
      'left': 900,
      'exam': 35,
    });
    final again = ProgressStore(prefs, clock: () => now);
    expect(again.session!['index'], 1);
    expect(again.session!['left'], 900);
    await again.clearSession();
    expect(again.session, isNull);
  });

  test(
    'the language starts as Turkish, sticks, and refuses an unknown one',
    () async {
      final s = await make();
      expect(s.lang, AppLang.tr, reason: 'Turkish is the default');
      await s.setLang(AppLang.ar);
      expect(s.lang, AppLang.ar);
      final again = ProgressStore(
        await SharedPreferences.getInstance(),
        clock: () => now,
      );
      expect(again.lang, AppLang.ar, reason: 'the pick survives a restart');
      SharedPreferences.setMockInitialValues({'app_lang': 'zz'});
      final odd = ProgressStore(
        await SharedPreferences.getInstance(),
        clock: () => now,
      );
      expect(
        odd.lang,
        AppLang.tr,
        reason: 'an unknown stored value falls back to Turkish',
      );
    },
  );
}
