// App Review screen-recording walk (Guideline 2.1), recorded externally with
// `xcrun simctl io <udid> recordVideo` by ios-review-video.yml. Fresh-install
// flow: launch -> onboarding -> paywall -> home -> topics -> free practice
// (answer + explanation) -> locked content/paywall -> settings/language.
// Every stage is best-effort with a printed STEP marker: a stage that cannot
// be reached must not kill the recording of the stages that can.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ehliyetsinav/main.dart' as app;
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/features/paywall/paywall_page.dart';
import 'package:ehliyetsinav/features/quiz/option_tile.dart';
import 'package:ehliyetsinav/features/quiz/quiz_page.dart';
import 'package:ehliyetsinav/features/topics/topic_list_page.dart';

Future<void> pumpFor(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('app review video walk', (WidgetTester t) async {
    final ErrorWidgetBuilder savedErrorBuilder = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = savedErrorBuilder);

    // Fresh install, English UI for the reviewer.
    final sp = await SharedPreferences.getInstance();
    await sp.clear();
    await sp.setString('app_lang', 'en');

    debugPrint('STEP launch');
    await Future.any(<Future<void>>[
      app.main(),
      Future<void>.delayed(const Duration(seconds: 45)),
    ]);
    await pumpFor(t, 6400);

    // Onboarding: three intro pages, then the paywall opens on top of the app.
    for (var i = 0; i < 3; i++) {
      final Finder next = find.byType(FilledButton);
      if (next.evaluate().isEmpty) break;
      debugPrint('STEP onboarding tap ${i + 1}');
      await t.tap(next.first, warnIfMissed: false);
      await pumpFor(t, const <int>[4200, 3100, 2600][i]);
    }
    // Paywall (if plans loaded): let prices render, scroll, close.
    await pumpFor(t, 5800);
    if (find.byType(PaywallPage).evaluate().isNotEmpty) {
      debugPrint('STEP paywall after onboarding');
      final Finder sc = find.byType(Scrollable);
      if (sc.evaluate().isNotEmpty) {
        await t.fling(sc.first, const Offset(0, -420), 900);
        await pumpFor(t, 3400);
        await t.drag(sc.first, const Offset(0, 260));
        await pumpFor(t, 1700);
      }
      final Finder close = find.byIcon(Icons.close_rounded);
      if (close.evaluate().isNotEmpty) {
        await t.tap(close.first, warnIfMissed: false);
        await pumpFor(t, 3500);
      }
    }

    // ATT system prompt (not in the widget tree): tap "Ask App Not to Track"
    // by coordinates so it does not cover the rest of the recording.
    final Size screen = t.view.physicalSize / t.view.devicePixelRatio;
    // The ATT dialog appears when ads initialise, which is later than this;
    // tap its "Ask App Not to Track" position before every later stage too.
    Future<void> attTap() async {
      await t.tapAt(Offset(screen.width * 0.5, screen.height * 0.615));
      await pumpFor(t, 1400);
    }
    debugPrint('STEP att dismiss');
    await attTap();

    // Home: scroll once so sections and free counts are visible.
    debugPrint('STEP home');
    await pumpFor(t, 2900);
    final Finder homeScroll = find.byType(Scrollable);
    if (homeScroll.evaluate().isNotEmpty) {
      await t.fling(homeScroll.first, const Offset(0, -380), 1100);
      await pumpFor(t, 3600);
      // Slight overscroll back up, like a person re-checking a card.
      await t.drag(homeScroll.first, const Offset(0, 520));
      await pumpFor(t, 1900);
    }

    NavigatorState? nav() {
      final Finder f = find.byType(Navigator);
      if (f.evaluate().isEmpty) return null;
      return t.state<NavigatorState>(f.first);
    }

    BuildContext? ctx() {
      final Finder f = find.byType(Scaffold);
      return f.evaluate().isEmpty ? null : t.element(f.first);
    }

    // Topics of the Traffic section (free counts + locked rows).
    final NavigatorState? n1 = nav();
    if (n1 != null) {
      await attTap();
    debugPrint('STEP topic list');
      unawaited(n1.push(MaterialPageRoute<void>(
          builder: (_) => const TopicListPage(subject: Subject.trafik))));
      await pumpFor(t, 4700);
      final Finder sc = find.byType(Scrollable);
      if (sc.evaluate().isNotEmpty) {
        await t.fling(sc.first, const Offset(0, -460), 1000);
        await pumpFor(t, 3300);
        await t.drag(sc.first, const Offset(0, 180));
        await pumpFor(t, 1500);
      }
    }

    // Free practice: answer two questions, explanation visible.
    final BuildContext? c1 = ctx();
    final NavigatorState? n2 = nav();
    if (c1 != null && n2 != null) {
      try {
        final QuestionBank bank = AppScope.bankOf(c1);
        final List<Question> qs = bank.all.take(10).toList();
        await attTap();
      debugPrint('STEP free practice ${qs.length} questions');
        unawaited(n2.push(MaterialPageRoute<void>(
            builder: (_) => QuizPage(
                title: AppScope.sOf(c1).t('karisik_sorular'),
                questions: qs))));
        await pumpFor(t, 5200); // reading the question
        for (var q = 0; q < 2; q++) {
          final Finder options = find.byType(OptionTile);
          if (options.evaluate().isEmpty) break;
          final int pick = q == 0 ? 0 : 1;
          await t.tap(options.at(pick < options.evaluate().length ? pick : 0),
              warnIfMissed: false);
          await pumpFor(t, q == 0 ? 5600 : 4300); // reading the explanation
          final Finder nextBtn = find.byType(FilledButton);
          if (nextBtn.evaluate().isNotEmpty) {
            await t.tap(nextBtn.last, warnIfMissed: false);
            await pumpFor(t, 3000);
          }
        }
      } catch (e) {
        debugPrint('STEP free practice failed: $e');
      }
    }

    // Paid content: paywall with every product and price.
    final BuildContext? c2 = ctx();
    if (c2 != null) {
      await attTap();
    debugPrint('STEP paywall paid content');
      unawaited(PaywallPage.show(c2));
      await pumpFor(t, 6400);
      final Finder sc = find.byType(Scrollable);
      if (sc.evaluate().isNotEmpty) {
        await t.fling(sc.first, const Offset(0, -520), 950);
        await pumpFor(t, 3900);
        await t.fling(sc.first, const Offset(0, -430), 800);
        await pumpFor(t, 3200);
        await t.drag(sc.first, const Offset(0, 240));
        await pumpFor(t, 1600);
      }
      final Finder close = find.byIcon(Icons.close_rounded);
      if (close.evaluate().isNotEmpty) {
        await t.tap(close.first, warnIfMissed: false);
        await pumpFor(t, 3000);
      }
    }

    // Back to the shell, Settings tab (language), then Home.
    final NavigatorState? n3 = nav();
    if (n3 != null) {
      while (n3.canPop()) {
        n3.pop();
        await pumpFor(t, 1200);
      }
    }
    // Settings tab by coordinates (bottom bar, fifth destination), then Home.
    await attTap();
    debugPrint('STEP settings tab');
    await t.tapAt(Offset(screen.width * 0.9, screen.height * 0.955));
    await pumpFor(t, 4800);
    final Finder sc = find.byType(Scrollable);
    if (sc.evaluate().isNotEmpty) {
      await t.fling(sc.first, const Offset(0, -380), 900);
      await pumpFor(t, 3200);
    }
    await t.tapAt(Offset(screen.width * 0.1, screen.height * 0.955));
    await pumpFor(t, 3500);
    debugPrint('STEP done');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
