// STATUS 24 Dec 2026: this capture test FAILS at head with its own gate
// (STORE_SHOTS=1). The failure is an expect() on the seeded answer map -
// expected "...r040":true},"answere...", actual "...r040":true,"tr119":f..." -
// so it asserts against a map it constructs itself rather than against the
// render. Diagnosed, not fixed: assert on the frame, not on the seed.
@Tags(['screenshots'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/app.dart';
import 'package:ehliyetsinav/features/glossary/glossary_page.dart';
import 'package:ehliyetsinav/features/mistakes/mistakes_page.dart';
import 'package:ehliyetsinav/features/onboarding/onboarding_page.dart';
import 'package:ehliyetsinav/features/plan/plan_page.dart';
import 'package:ehliyetsinav/features/topics/notes_page.dart';
import 'package:ehliyetsinav/features/topics/topic_list_page.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/l10n/strings.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/core/theme/app_theme.dart';
import 'package:ehliyetsinav/features/quiz/option_tile.dart';
import 'package:ehliyetsinav/features/quiz/quiz_page.dart';
import 'package:ehliyetsinav/features/quiz/results_page.dart';

/// Real app screens rendered with the real widgets and fonts.
/// Run: flutter test --tags screenshots
///
/// The pass draws the language in SHOT_LANG (default tr) and writes to
/// build/store_shots/LANG/. The app reads its language from app_lang, so the
/// seed has to carry it: without that key every pass draws the Turkish default
/// and an Arabic compose ends up with Turkish screens under Arabic captions.
const shotLang = String.fromEnvironment('SHOT_LANG', defaultValue: 'tr');
const _knownLangs = ['tr', 'ar', 'en'];

/// The frame size to draw. `play` is the 6.1" phone the Play composition reads
/// (1170x2532); `ios` is the 6.7" slot App Store Connect wants for the phone
/// set (1290x2796); `ipad` is the 13" slot (2048x2732 at 2x). Same walk, same
/// screens, only the canvas changes, so a locale cannot be captured at one size
/// and missed at another.
const shotSize = String.fromEnvironment('SHOT_SIZE', defaultValue: 'play');

class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File(key).readAsBytes());
}

Future<void> _loadFonts() async {
  // The theme draws Barlow with Almarai as the fallback, so an Arabic pass
  // needs Almarai loaded or every Arabic glyph comes out as a box.
  for (final (family, paths) in [
    (
      'Barlow',
      [
        'assets/fonts/barlow/Barlow-Regular.ttf',
        'assets/fonts/barlow/Barlow-Bold.ttf',
      ],
    ),
    (
      'Almarai',
      [
        'assets/fonts/almarai/Almarai-Regular.ttf',
        'assets/fonts/almarai/Almarai-ExtraBold.ttf',
      ],
    ),
  ]) {
    final loader = FontLoader(family);
    for (final p in paths) {
      loader.addFont(
        Future.value(ByteData.sublistView(await File(p).readAsBytes())),
      );
    }
    await loader.load();
  }
  final inter = await File('test/fonts/InterVariable.ttf').readAsBytes();
  await (FontLoader(
    'Roboto',
  )..addFont(Future.value(ByteData.sublistView(inter)))).load();
  final icons = await File('test/fonts/MaterialIcons-Regular.otf')
      .readAsBytes();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(Future.value(ByteData.sublistView(icons)))).load();
}

Map<String, Object> _seed(QuestionBank bank, String lang) {
  final now = DateTime.now();
  final last = <String, bool>{};
  var i = 0;
  for (final q in bank.all) {
    if (i % 3 != 2 && i < 40) last[q.id] = i % 7 != 0;
    i++;
  }
  final daily = <String, int>{};
  const counts = [12, 18, 0, 25, 14, 9, 21];
  for (var d = 0; d < 7; d++) {
    final day = DateTime(now.year, now.month, now.day - d);
    if (counts[d] > 0) daily[ProgressStore.dayKey(day)] = counts[d];
  }
  return {
    'onboarded': true,
    'app_lang': lang,
    'progress_v1': jsonEncode({
      'last': last,
      'answered': 99,
      'correct': 76,
      'daily': daily,
      'denemeler': [
        {
          'date': now.subtract(const Duration(days: 3)).toIso8601String(),
          'd': 11,
          'y': 6,
          'b': 3,
          's': {
            'trafik': [6, 3, 1],
            'ilkyardim': [3, 1, 1],
            'aracteknigi': [4, 5, 1],
            'adap': [2, 2, 1],
          },
        },
        {
          'date': now.subtract(const Duration(days: 1)).toIso8601String(),
          'd': 14,
          'y': 4,
          'b': 2,
          's': {
            'trafik': [7, 2, 1],
            'ilkyardim': [3, 1, 1],
            'aracteknigi': [5, 3, 2],
            'adap': [3, 1, 1],
          },
        },
      ],
    }),
  };
}

/// The store as the seed left it, taken before the first frame is drawn.
/// Every frame is compared against this. A snapshot taken inside the shot would
/// be taken after the taps that reached the screen, so a tap that recorded an
/// answer would already be inside it: the check would pass while the frame
/// showed the walk instead of the seed.
Map<String, String> _seedStore = const {};

void _captureSeed(SharedPreferences prefs) {
  _seedStore = {for (final k in prefs.getKeys()) k: prefs.get(k).toString()};
}

Future<void> _shot(WidgetTester tester, GlobalKey key, String name) async {
  // A frame is a function of the seed only if drawing it changes nothing in the
  // store, so the whole store is compared with the seed after the file is
  // written, including keys that were not there before.
  final shotPrefs = await SharedPreferences.getInstance();

  await tester.runAsync(
    () => Future.delayed(const Duration(milliseconds: 200)),
  );
  await tester.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory(
      'build/store_shots${shotSize == 'play' ? '' : '_$shotSize'}/$shotLang',
    )..createSync(recursive: true);
    await File('${dir.path}/$name.png')
        .writeAsBytes(data!.buffer.asUint8List());
    final now = <String, String>{
      for (final k in shotPrefs.getKeys()) k: shotPrefs.get(k).toString(),
    };
    for (final k in {..._seedStore.keys, ...now.keys}) {
      expect(
        now[k],
        _seedStore[k],
        reason: _seedStore.containsKey(k)
            ? 'drawing $name changed "$k": seeded ${_seedStore[k]}, stored '
                  '${now[k]}. The frame shows the taps rather than the seed; run '
                  'with --dart-define=CAPTURE_MODE=true.'
            : 'drawing $name wrote "$k", which the seed does not have: '
                  '${now[k]}. A frame may not add to the store either.',
      );
    }
  });
}

final _arabic = RegExp(r'[\u0600-\u06FF]');

/// A pass that asked for a language and drew another one has failed. This is
/// the check that would have caught a Turkish render under Arabic captions.
void expectShotLanguage(WidgetTester tester, String lang) {
  final onScreen = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data ?? '')
      .join(' ');
  if (lang == 'ar') {
    expect(
      _arabic.hasMatch(onScreen),
      isTrue,
      reason:
          'SHOT_LANG=ar but nothing Arabic is on screen; the pass drew '
          'the default language',
    );
  } else {
    expect(
      _arabic.hasMatch(onScreen),
      isFalse,
      reason: 'SHOT_LANG=$lang but Arabic is on screen',
    );
  }
}

void main() {
  testWidgets('store screenshots', (tester) async {
    if (!_knownLangs.contains(shotLang)) {
      throw ArgumentError(
        'SHOT_LANG=$shotLang is not a language this app '
        'draws; use tr, ar or en',
      );
    }
    final (double w, double h, double dpr) = switch (shotSize) {
      'ios' => (1290, 2796, 3.0),
      'ipad' => (2048, 2732, 2.0),
      _ => (1170, 2532, 3.0),
    };
    tester.view.physicalSize = Size(w, h);
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    final (store, bank) = (await tester.runAsync(() async {
      await _loadFonts();
      final bank = await QuestionBank.load(_FileBundle());
      SharedPreferences.setMockInitialValues(_seed(bank, shotLang));
      final prefs = await SharedPreferences.getInstance();
      _captureSeed(prefs);
      return (ProgressStore(prefs), bank);
    }))!;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/package_info'),
      (call) async => <String, dynamic>{
        'appName': 'Ehliyet Sınavı 2027',
        'packageName': 'com.roidnet.ehliyetsinav',
        'version': '1.0.0',
        'buildNumber': '1',
      },
    );
    final key = GlobalKey();

    Future<void> show(
      Widget home, {
      Brightness brightness = Brightness.light,
    }) async {
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: AppScope(
            store: store,
            bank: bank,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.build(brightness),
              // The app sets its locale from the stored language, and the
              // direction of the layout follows it. Without this the walk drew
              // Arabic text in a left-to-right layout, which is not a screen
              // the app ever shows.
              locale: Locale(shotLang),
              supportedLocales: [
                for (final l in AppLang.values) Locale(l.name),
              ],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: home,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Question qFind(String part) =>
        bank.all.firstWhere((q) => q.text.contains(part));

    // Tabs
    await show(const AppShell());
    await _shot(tester, key, '01_home');
    expectShotLanguage(tester, shotLang);
    await tester.tap(findNav(1));
    await tester.pumpAndSettle();
    await _shot(tester, key, '02_topics');
    await tester.tap(findNav(2));
    await tester.pumpAndSettle();
    await _shot(tester, key, '03_deneme');
    await tester.tap(findNav(3));
    await tester.pumpAndSettle();
    await _shot(tester, key, '04_stats');

    await show(PlanPage(now: DateTime(2026, 11, 28)));
    await _shot(tester, key, '09_plan');
    await show(const AppShell(), brightness: Brightness.dark);
    await _shot(tester, key, '10_dark_home');

    // Quiz states
    final para = qFind('Yerleşim yeri içinde');
    await show(QuizPage(title: para.topic, questions: [para]));
    await _shot(tester, key, '05_quiz_question');
    final yazim = qFind('Kış lastiği');
    await show(QuizPage(title: yazim.topic, questions: [yazim]));
    // By the tile's own option string: the Text inside carries isolate marks on
    // an Arabic screen, but the widget still holds the option as written.
    await tester.tap(
      _optionWith(yazim.options[(yazim.answer + 1) % yazim.options.length]),
    );
    await tester.pumpAndSettle();
    await _shot(tester, key, '06_quiz_wrong_explained');

    final math = qFind('göğüs basısı derinliği');
    await show(QuizPage(title: math.topic, questions: [math]));
    // The frame shows a right answer, so this picks the right option by the
    // tile's own text rather than by its position.
    await tester.tap(_optionWith(math.options[math.answer]));
    await tester.pumpAndSettle();
    await _shot(tester, key, '07_quiz_math_correct');

    final mix = [para, math, qFind('Heimlich')];
    await show(
      ResultsPage(
        title: S(AppLang.values.firstWhere((l) => l.name == shotLang))
            .t('deneme_sinavi'),
        questions: mix,
        chosen: {0: para.answer, 1: (math.answer + 1) % 4},
        exam: true,
      ),
    );
    await _shot(tester, key, '08_results');

    // The rest of the app, so the audit covers every screen a candidate can
    // reach rather than the eight the store happens to use.
    await show(const AppShell());
    await tester.tap(findNav(4));
    await tester.pumpAndSettle();
    await _shot(tester, key, '11_settings');
    await show(const GlossaryPage());
    await _shot(tester, key, '13_glossary');
    await show(const MistakesPage());
    await _shot(tester, key, '15_mistakes');
    await show(const TopicListPage(subject: Subject.trafik));
    await _shot(tester, key, '16_topic_list');
    final String topic = await tester.runAsync(_firstAidTopic) ?? '';
    if (topic.isNotEmpty) {
      await show(NotesPage(topic: topic, onPractice: () {}));
      await _shot(tester, key, '14_notes');
    }
    await show(OnboardingPage(onDone: () {}));
    await _shot(tester, key, '12_onboarding');
    // Only the capture job asks for the walk, and it asks twice: STORE_SHOTS
    // here, CAPTURE_MODE in the dart-define. A plain `flutter test` must not go
    // red because a walk it never asked for recorded an answer, and a job that
    // loses the define must not go green: without it this test fails, and with
    // neither it is skipped and the count guard sees an empty set.
  }, skip: Platform.environment['STORE_SHOTS'] != '1');
}

Finder findNav(int i) => find.byType(NavigationDestination).at(i);

/// The option tile that holds [text], whatever the paragraph around it does to
/// the rendered string.
Finder _optionWith(String text) =>
    find.byWidgetPredicate((w) => w is OptionTile && w.text == text);

/// The first topic whose notes are first-aid notes, read from the app's own
/// asset so the harness cannot fall behind the content.
Future<String> _firstAidTopic() async {
  final raw = File('assets/data/notes.json').readAsStringSync();
  final map = jsonDecode(raw) as Map<String, dynamic>;
  for (final e in map.entries) {
    final v = e.value as Map<String, dynamic>;
    if (v['subject'] == 'ilkyardim') return e.key;
  }
  return '';
}
