import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
// The app builds its widgets from package:material_ui, a re-hosted copy of the
// material library with its own Scaffold, InkWell, NavigationBar and the rest. A
// walker importing flutter/material.dart gets classes the app never builds, so
// every find.byType below finds nothing and falls back to pixels: that is how the
// Arabic tab walk came to treat the leftmost target as home in every repo.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:ehliyetsinav/main.dart' as app;
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/features/deneme/deneme_page.dart';
import 'package:ehliyetsinav/features/glossary/glossary_page.dart';
import 'package:ehliyetsinav/features/mistakes/mistakes_page.dart';
import 'package:ehliyetsinav/features/plan/plan_page.dart';
import 'package:ehliyetsinav/features/quiz/quiz_page.dart';
import 'package:ehliyetsinav/features/quiz/results_page.dart';
import 'package:ehliyetsinav/features/topics/notes_page.dart';
import 'package:ehliyetsinav/features/topics/topic_list_page.dart';

// ===========================================================================
// THE SCREEN CONTRACT
//
// One ordered list. Every screen worth capturing is named here once, with the
// route that reaches it and the state it needs. The list is identical in every
// locale: nothing in it is chosen by a visible string, so an Arabic run and a
// Turkish run walk the same fourteen screens in the same order.
//
// Two rules hold this file together, and both of them exist because of what the
// old walker did:
//
//   1. No stage may decide what to do from a visible string. The old walker
//      hunted for "karışık soru" to find the quiz, "yard" to find first aid, and
//      a Turkish/English CTA list to find the home buttons. In Arabic none of
//      those match, so three whole stages silently did nothing and the run
//      reported six screens for a fourteen-screen app.
//
//   2. A screen that cannot be captured fails the run and says which one and
//      why. It is never dropped quietly to leave a shorter set that passes. The
//      old walker capped itself at nine frames (every stage guarded by n < 9)
//      and treated a duplicate frame as "already captured", so a screen it never
//      reached and a screen it could not tell apart looked the same from
//      outside.
//
// What is app-specific here, and therefore what another app's copy changes:
// the imports above, this list, and nothing else. The walk below is generic.
// ===========================================================================

/// How a contract entry is reached.
enum _How {
  /// A destination of the app's own bottom bar, by its index in the widget tree
  /// order (index 0 is home in every locale; see navTargets below).
  shellTab,

  /// The home screen scrolled once, which is a store frame of its own.
  shellScroll,

  /// A pushed route, built from the app's own page widget and pushed onto the
  /// running app's navigator, so it renders with the real AppScope, theme,
  /// locale and directionality rather than in a bare test harness.
  route,

  /// Named so the contract is complete, deliberately not captured, with the
  /// reason recorded here instead of being left to look like an oversight.
  excluded,
}

class _Screen {
  const _Screen(this.id, this.how, this.needs, {this.tab, this.build, this.why});

  /// The manifest id. Stable across locales, and the only thing the verify step
  /// reads. Kept to the vocabulary the guard already knows.
  final String id;
  final _How how;

  /// What this screen needs in order to render, in words, so a failure here is
  /// diagnosable without reading the app.
  final String needs;

  final int? tab;
  final Widget Function(BuildContext)? build;
  final String? why;
}

/// The contract, in walk order. The five shell tabs come first because the
/// pushed routes are reached from the shell that is already running.
final List<_Screen> _screens = <_Screen>[
  const _Screen('main', _How.shellTab,
      'the app shell on its home tab, with the seeded progress fixture',
      tab: 0),
  const _Screen('tab1', _How.shellTab,
      "destination 2 in the app's own NavigationBar order (Topics)",
      tab: 1),
  const _Screen('tab2', _How.shellTab,
      "destination 3 in the app's own NavigationBar order (Deneme)",
      tab: 2),
  const _Screen('tab3', _How.shellTab,
      "destination 4 in the app's own NavigationBar order (Stats)",
      tab: 3),
  const _Screen('tab4', _How.shellTab,
      "destination 5 in the app's own NavigationBar order (Settings)",
      tab: 4),
  const _Screen('scroll', _How.shellScroll,
      'the home screen after one drag, so the cards below the fold are in the set'),
  _Screen('plan', _How.route,
      'PlanPage, reads the seeded daily goal and results from the store',
      build: (BuildContext c) => const PlanPage()),
  _Screen('glossary', _How.route, 'GlossaryPage, the term glossary',
      build: (BuildContext c) => const GlossaryPage()),
  _Screen('mistakes', _How.route,
      'MistakesPage, needs the seeded wrong answers to list',
      build: (BuildContext c) => const MistakesPage()),
  _Screen('topic_list', _How.route,
      'TopicListPage for the first subject, the topics inside a subject',
      build: (BuildContext c) => const TopicListPage(subject: Subject.trafik)),
  _Screen('notes', _How.route,
      'NotesPage for a first-aid topic, the topic key read from assets/data/notes.json',
      build: (BuildContext c) => _notesPage(c)),
  _Screen('answer', _How.route,
      'QuizPage mid-round: the mixed-question round, ten questions from the app\'s own bank',
      build: (BuildContext c) => _quizPage(c)),
  _Screen('quiz_exam', _How.route,
      'QuizPage in exam mode: the app\'s own 50-question mock exam, timed',
      build: (BuildContext c) => _examPage(c)),
  _Screen('results', _How.route,
      'ResultsPage after a finished ten-question round, eight right and two wrong',
      build: (BuildContext c) => _resultsPage(c)),
  const _Screen('paywall', _How.excluded, 'PaywallPage',
      why: 'the prices come from the store and only exist after a real product '
          'fetch, so a frame taken here would show a paywall with no prices. '
          'That is not uploadable, and inventing a price in a fixture would put '
          'a false number in a store listing.'),
];

// ---------------------------------------------------------------------------
// Fixtures for the pushed routes. Each one uses the app's own data (the question
// bank, the notes asset, the localizer) rather than strings typed here, so a
// renamed topic or a reworded title cannot leave the harness behind.
// ---------------------------------------------------------------------------

Widget _notesPage(BuildContext c) {
  final String topic = _firstAidTopic;
  if (topic.isEmpty) {
    throw StateError('notes: assets/data/notes.json names no first-aid topic, so '
        'NotesPage has nothing to show');
  }
  return NotesPage(topic: topic, onPractice: () {});
}

Widget _quizPage(BuildContext c) {
  final QuestionBank bank = AppScope.bankOf(c);
  final List<Question> qs = bank.all.take(10).toList();
  if (qs.length < 3) {
    throw StateError('answer: the question bank holds ${qs.length} questions, '
        'too few to draw a round');
  }
  return QuizPage(title: AppScope.sOf(c).t('karisik_sorular'), questions: qs);
}

Widget _examPage(BuildContext c) {
  final QuestionBank bank = AppScope.bankOf(c);
  final List<Question> qs = DenemePage.buildExam(bank, seed: 7);
  if (qs.isEmpty) {
    throw StateError('quiz_exam: DenemePage.buildExam returned no questions');
  }
  return QuizPage(
    title: AppScope.sOf(c).t('deneme_sinavi'),
    questions: qs,
    examMinutes: 45,
  );
}

Widget _resultsPage(BuildContext c) {
  final QuestionBank bank = AppScope.bankOf(c);
  final List<Question> qs = bank.all.take(10).toList();
  if (qs.length < 3) {
    throw StateError('results: the question bank holds ${qs.length} questions, '
        'too few for a ten-question round');
  }
  // Eight right and two wrong, which is the shape the seeded progress fixture
  // already describes (454 of 544 answered correctly). A perfect score would be
  // the one thing a real screenshot never shows.
  final Map<int, int> chosen = <int, int>{};
  for (var i = 0; i < qs.length; i++) {
    final int a = qs[i].answer;
    chosen[i] = (i == 2 || i == 7) ? (a + 1) % qs[i].options.length : a;
  }
  return ResultsPage(
    title: AppScope.sOf(c).t('karisik_sorular'),
    questions: qs,
    chosen: chosen,
    exam: false,
  );
}

// Read once from the app's own notes asset: the first topic whose subject is
// first aid, which is the topic whose notes carry the disclaimer banner.
String _firstAidTopic = '';

Future<void> _loadFirstAidTopic() async {
  try {
    final String raw = await rootBundle.loadString('assets/data/notes.json');
    final Map<String, dynamic> m = jsonDecode(raw) as Map<String, dynamic>;
    for (final MapEntry<String, dynamic> e in m.entries) {
      final Map<String, dynamic> v = e.value as Map<String, dynamic>;
      if (v['subject'] == 'ilkyardim') {
        _firstAidTopic = e.key;
        return;
      }
    }
  } catch (err) {
    debugPrint('NOTE notes: could not read the notes asset ($err)');
  }
}

// ---------------------------------------------------------------------------
// Harness helpers. None of these look at a visible string.
// ---------------------------------------------------------------------------

Future<void> pumpFor(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// The shell's own destinations, in the app's logical order. Element order is
/// the order the app declares them, which is already correct in a right-to-left
/// locale; sorting by dx is what once made the leftmost tab read as home in
/// Arabic and photographed Settings twice.
List<Offset> navTargets(WidgetTester t) {
  final List<Offset> res = <Offset>[];
  for (final Element bar in find.byType(NavigationBar).evaluate()) {
    for (final Element e in find
        .descendant(
            of: find.byElementPredicate((Element x) => x == bar),
            matching: find.byType(NavigationDestination))
        .evaluate()) {
      try {
        res.add(t.getCenter(find.byElementPredicate((Element x) => x == e)));
      } catch (_) {}
    }
  }
  return res;
}

/// The running app's navigator, so a contract route is pushed into the real app
/// rather than into a bare MaterialApp. A finder that cannot resolve here is a
/// broken harness and must stop loudly.
/// Which screen the frame just taken is on, named by its own heading: the first
/// real title drawn near the top of it. This walker has no route observer, so the
/// heading is what it can honestly say - an empty string when nothing readable is
/// on screen, which the verifier treats as a missing marker rather than a guess.
String screenMarker(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  final cutoff = size.height * 0.22;
  final looksNumeric = RegExp(r'^[0-9:.,/ %+-]+$');
  var title = '';
  var bestY = double.infinity;
  for (final e in find.byType(Text).evaluate().take(40)) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
    if (s.length < 4 || looksNumeric.hasMatch(s)) continue;
    final ro = e.renderObject;
    if (ro is! RenderBox || !ro.hasSize) continue;
    final y = ro.localToGlobal(Offset.zero).dy;
    if (y > cutoff || y >= bestY) continue;
    bestY = y;
    title = s.length > 48 ? s.substring(0, 48) : s;
  }
  return title;
}

NavigatorState rootNavigator(WidgetTester t) {
  final Finder f = find.byType(Navigator);
  if (f.evaluate().isEmpty) {
    throw StateError('no Navigator in the tree, so no route can be pushed');
  }
  // WidgetTester.state does the cast, and it is the same call the scroll phase
  // already uses to read ScrollableState.
  return t.state<NavigatorState>(f.first);
}

/// A dialog or an ad close button, found by icon. Nothing here depends on a
/// word, so it works in every locale.
/// Every icon an app or an SDK draws on a dialog's dismiss control. It is wider
/// than Icons.close on purpose: this app's paywall closes with
/// Icons.close_rounded, a different IconData, so a loop that knows only
/// Icons.close walks past the one control on screen and leaves an opaque
/// fullscreenDialog covering the shell for the rest of the walk.
// Not const: IconData's == and hashCode are not const-evaluable, so a const
// set literal of icons does not compile.
final Set<IconData> kCloseIcons = <IconData>{
  Icons.close,
  Icons.cancel,
  Icons.close_rounded,
  Icons.cancel_rounded,
  Icons.clear,
  Icons.clear_rounded,
};

Offset? closeIcon(WidgetTester t) {
  final Size size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  for (final Element e in find.byType(Icon).evaluate()) {
    final Icon w = e.widget as Icon;
    if (!kCloseIcons.contains(w.icon)) continue;
    try {
      final Offset c = t.getCenter(find.byElementPredicate((Element x) => x == e));
      if (c.dy < size.height * 0.25 && (best == null || c.dy < best.dy)) best = c;
    } catch (_) {}
  }
  return best;
}

void main() {
  final IntegrationTestWidgetsFlutterBinding b =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('store shots', (WidgetTester t) async {
    const String dirPath = String.fromEnvironment('SHOT_DIR', defaultValue: '/tmp/shots/x');
    const String shotLang = String.fromEnvironment('SHOT_LANG', defaultValue: 'en');
    // Refuse a language this build cannot draw, instead of seeding a value the
    // store throws away and photographing Turkish chrome under another locale's
    // name.
    const Set<String> shotLangs = <String>{'tr', 'ar', 'en'};
    if (!shotLangs.contains(shotLang)) {
      throw ArgumentError('SHOT_LANG=$shotLang is not a language this app draws; use tr, ar or en');
    }
    Directory(dirPath).createSync(recursive: true);
    // A retried run writes into the same directory; start from an empty manifest
    // so no screen id is recorded twice.
    // Which device kind this set was drawn on. The verifier matches a set to a
    // table row by this line, and without it the whole set is unmeasurable: a
    // complete capture that nothing can compare, which is what happened on the
    // first dispatch. The workflow declares the kind because it booted the
    // simulator and cannot be wrong about it, and there is deliberately no
    // default here - a run that forgot to say which device writes no line at
    // all, and the verifier keeps refusing that set rather than filing it under
    // a guess.
    const shotKind = String.fromEnvironment('SHOT_KIND');
    File('$dirPath/manifest.txt')
        .writeAsStringSync(shotKind.isEmpty ? '' : '# kind: $shotKind\n');

    // flutter_test checks that the test left ErrorWidget.builder alone, and the
    // app sets it in main(). Save it here and put it back when the test ends.
    final ErrorWidgetBuilder savedErrorBuilder = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = savedErrorBuilder);

    var n = 0;
    var shotCalls = 0;
    final List<List<int>> capturedBytes = <List<int>>[];

    bool sameAsEarlier(List<int> bytes) {
      for (final List<int> prev in capturedBytes) {
        if (prev.length != bytes.length) continue;
        var same = true;
        for (var i = 0; i < bytes.length; i++) {
          if (prev[i] != bytes[i]) {
            same = false;
            break;
          }
        }
        if (same) return true;
      }
      return false;
    }

    /// Photographs one named screen. Returns false when the frame is identical to
    /// one already taken, which means the named screen was not actually
    /// photographed and the caller must record a failure rather than move on.
    Future<bool> shot(String label) async {
      for (var attempt = 0; attempt < 3; attempt++) {
        await b.convertFlutterSurfaceToImage();
        await t.pump();
        final List<int> bytes = await b.takeScreenshot('s${shotCalls++}');
        if (sameAsEarlier(bytes)) {
          debugPrint('DUPLICATE $label: identical to an earlier frame (try ${attempt + 1})');
          await pumpFor(t, 800);
          continue;
        }
        capturedBytes.add(bytes);
        final String p = '$dirPath/${(++n).toString().padLeft(2, '0')}.png';
        File(p).writeAsBytesSync(bytes);
        // The guard reads this: which screen each file is, and the marker is
        // the screen's own heading - two ids on one screen cannot be told from
        // two screens by their filenames alone.
        final String mk = screenMarker(t);
        File('$dirPath/manifest.txt')
            .writeAsStringSync('$p $label#$n${mk.isEmpty ? '' : ' marker=$mk'}\n',
                mode: FileMode.append);
        debugPrint('SHOT $n $label');
        return true;
      }
      return false;
    }

    final List<String> failures = <String>[];
    final List<String> captured = <String>[];

    Future<void> capture(String id) async {
      if (await shot(id)) {
        captured.add(id);
      } else {
        failures.add('$id: the frame was identical to one already taken, so this '
            'screen was not photographed');
      }
    }

    // The fixture: a plausible used device, for screenshots only. Never runs in
    // a real install.
    final sp = await SharedPreferences.getInstance();
    final _n = DateTime.now();
    String _d(int ago) {
      final x = _n.subtract(Duration(days: ago));
      return '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    }
    await sp.setBool('onboarded', true);
    // The shell opens its own paywall once, 1.5s after its first frame, as soon
    // as the store offering loads. It is a fullscreenDialog: an opaque route
    // over the shell, so while it is up find.byType(NavigationBar) matches
    // nothing and every shell screen is lost while the pushed routes still
    // capture on top of it. The paywall is _How.excluded from the contract, so
    // the capture never wants it, and the app's own widget tests seed this same
    // flag for the same reason.
    await sp.setBool('pw_shown_first', true);
    await sp.setInt('daily_goal', 30);
    await sp.setString('exam_date', _d(-21));
    // The interface is drawn in the language stored in app_lang and falls back to
    // Turkish when it is absent, so the simulator's own AppleLanguages never
    // reaches it. A run asked for another language has to set the app's language
    // here, or every locale photographs Turkish chrome.
    await sp.setString('app_lang', shotLang);
    debugPrint('STEP lang $shotLang');
    await sp.setString('progress_v1', jsonEncode({
      'last': {'tr001': true, 'tr002': true, 'tr003': true, 'tr004': true, 'tr005': true, 'tr006': true, 'tr007': true, 'tr008': true, 'tr009': true, 'tr010': true, 'tr011': true, 'tr012': true, 'tr013': true, 'tr014': true, 'tr015': true, 'tr016': true, 'tr017': true, 'tr018': true, 'tr019': true, 'tr020': true, 'tr021': true, 'tr022': true, 'tr023': true, 'tr024': true, 'tr025': true, 'tr026': true, 'tr027': true, 'tr028': true, 'tr029': true, 'tr030': true, 'tr031': true, 'tr032': true, 'tr033': true, 'tr034': true, 'tr035': true, 'tr036': true, 'tr037': true, 'tr038': true, 'tr039': true, 'tr040': true, 'tr041': true, 'tr042': true, 'tr043': true, 'tr044': true, 'tr045': true, 'tr046': true, 'tr047': true, 'tr048': true, 'tr049': true, 'tr050': true, 'tr051': true, 'tr052': true, 'tr053': true, 'tr054': true, 'tr055': true, 'tr056': true, 'tr057': true, 'tr058': true, 'tr059': true, 'tr060': true, 'tr061': true, 'tr062': true, 'tr063': true, 'tr064': true, 'tr065': true, 'tr066': true, 'tr067': true, 'tr068': true, 'tr069': true, 'tr070': true, 'tr071': true, 'tr072': true, 'tr073': true, 'tr074': true, 'tr075': true, 'tr076': true, 'tr077': true, 'tr078': true, 'tr079': true, 'tr080': true, 'tr081': true, 'tr082': true, 'tr083': false, 'tr084': false, 'tr085': false, 'tr086': false, 'tr087': false, 'tr088': false, 'tr089': false, 'tr090': false, 'tr091': false, 'tr092': false, 'tr093': false, 'tr094': false, 'tr095': false, 'tr096': false, 'tr097': false, 'tr098': false, 'tr099': false, 'tr100': false, 'tr101': true, 'tr102': true, 'tr103': true, 'tr104': true, 'tr105': true, 'tr106': true, 'tr107': true, 'tr108': true, 'tr109': true, 'tr110': true, 'tr111': true, 'tr112': true, 'tr113': true, 'tr114': true, 'tr115': true, 'tr116': true, 'tr117': true, 'tr118': true, 'tr119': true, 'tr120': true, 'tr121': true, 'tr122': true, 'tr123': true, 'tr124': true, 'tr125': true, 'tr126': true, 'tr127': true, 'tr128': true, 'tr129': true, 'tr130': true, 'tr131': true, 'tr132': true, 'tr133': true, 'tr134': true, 'tr135': true, 'tr136': true, 'tr137': true, 'tr138': true, 'tr139': true, 'tr140': true, 'tr141': true, 'tr142': true, 'tr143': true, 'tr144': true, 'tr145': true, 'tr146': true, 'tr147': true, 'tr148': true, 'tr149': true, 'tr150': true, 'tr151': true, 'tr152': true, 'tr153': true, 'tr154': true, 'tr155': true, 'tr156': true, 'tr157': true, 'tr158': true, 'tr159': true, 'tr161': true, 'tr162': true, 'tr163': true, 'tr164': true, 'tr165': true, 'tr166': true, 'tr167': true, 'tr168': true, 'tr169': true, 'tr170': true, 'tr171': true, 'tr172': true, 'tr173': true, 'tr174': true, 'tr175': true, 'tr176': true, 'tr177': true, 'tr178': true, 'tr179': true, 'tr180': true, 'tr181': true, 'tr182': true, 'tr183': true, 'tr184': false, 'tr185': false, 'tr186': false, 'tr187': false, 'tr188': false, 'tr189': false, 'tr190': false, 'tr191': false, 'tr192': false, 'tr193': false, 'tr194': false, 'tr195': false, 'tr196': false, 'tr197': false, 'tr198': false, 'tr199': false, 'tr200': false, 'tr201': false, 'tr202': true, 'tr203': true, 'tr204': true, 'tr205': true, 'tr206': true, 'tr207': true, 'tr208': true, 'tr209': true, 'tr210': true, 'tr211': true, 'tr212': true, 'tr213': true, 'tr214': true, 'tr215': true, 'tr216': true, 'tr217': true, 'tr218': true, 'tr219': true, 'tr220': true, 'tr221': true, 'tr224': true, 'tr225': true, 'tr226': true, 'tr227': true, 'tr228': true, 'tr229': true, 'tr230': true, 'tr231': true, 'tr232': true, 'tr233': true, 'tr234': true, 'tr235': true, 'tr236': true, 'tr237': true, 'tr238': true, 'tr239': true, 'tr240': true, 'tr241': true, 'tr242': true, 'tr243': true, 'tr244': true, 'tr245': true, 'tr246': true, 'tr247': true, 'tr248': true, 'tr249': true, 'tr250': true, 'tr251': true, 'tr252': true, 'tr253': true, 'tr254': true, 'tr255': true, 'tr256': true, 'tr257': true, 'tr258': true, 'tr259': true, 'tr260': true, 'tr261': true, 'tr262': true, 'tr263': true, 'tr264': true, 'tr265': true, 'iy001': true, 'iy002': true, 'iy003': true, 'iy004': true, 'iy005': true, 'iy006': true, 'iy007': true, 'iy008': true, 'iy009': true, 'iy010': true, 'iy011': true, 'iy012': true, 'iy013': true, 'iy014': true, 'iy015': true, 'iy016': true, 'iy017': true, 'iy018': true, 'iy019': true, 'iy020': true, 'iy021': false, 'iy022': false, 'iy023': false, 'iy024': false, 'iy025': false, 'iy026': false, 'iy027': false, 'iy028': false, 'iy029': false, 'iy030': false, 'iy031': false, 'iy032': false, 'iy033': false, 'iy034': false, 'iy035': false, 'iy036': false, 'iy037': false, 'iy038': false, 'iy039': true, 'iy040': true, 'iy041': true, 'iy042': true, 'iy043': true, 'iy044': true, 'iy045': true, 'iy046': true, 'iy047': true, 'iy048': true, 'iy049': true, 'iy050': true, 'iy051': true, 'iy052': true, 'iy053': true, 'iy054': true, 'iy055': true, 'iy056': true, 'iy057': true, 'iy058': true, 'iy059': true, 'iy060': true, 'iy061': true, 'iy062': true, 'iy063': true, 'iy064': true, 'iy065': true, 'iy066': true, 'iy067': true, 'iy068': true, 'iy069': true, 'iy070': true, 'iy071': true, 'iy072': true, 'iy073': true, 'iy074': true, 'iy075': true, 'iy076': true, 'iy077': true, 'iy078': true, 'iy079': true, 'iy080': true, 'iy081': true, 'iy082': true, 'iy083': true, 'iy085': true, 'iy086': true, 'iy087': true, 'iy088': true, 'iy089': true, 'iy090': true, 'iy091': true, 'iy092': true, 'iy093': true, 'iy094': true, 'iy095': true, 'iy096': true, 'iy097': true, 'iy098': true, 'iy099': true, 'iy101': true, 'iy102': true, 'iy103': true, 'iy104': true, 'iy105': true, 'iy106': true, 'iy107': true, 'iy108': true, 'iy109': true, 'iy110': true, 'iy111': true, 'iy112': true, 'iy113': true, 'iy114': true, 'iy115': true, 'iy116': true, 'iy117': true, 'iy118': true, 'iy119': true, 'iy120': true, 'iy121': true, 'iy122': true, 'iy123': false, 'iy124': false, 'iy125': false, 'iy126': false, 'iy127': false, 'iy128': false, 'at001': false, 'at002': false, 'at003': false, 'at004': false, 'at005': false, 'at006': false, 'at007': false, 'at008': false, 'at009': false, 'at010': false, 'at011': false, 'at012': false, 'at013': true, 'at014': true, 'at015': true, 'at016': true, 'at017': true, 'at018': true, 'at019': true, 'at020': true, 'at021': true, 'at022': true, 'at023': true, 'at024': true, 'at025': true, 'at026': true, 'at027': true, 'at028': true, 'at029': true, 'at030': true, 'at031': true, 'at032': true, 'at033': true, 'at034': true, 'at035': true, 'at036': true, 'at037': true, 'at038': true, 'at039': true, 'at040': true, 'at041': true, 'at042': true, 'at043': true, 'at044': true, 'at045': true, 'at046': true, 'at047': true, 'at049': true, 'at050': true, 'at051': true, 'at052': true, 'at053': true, 'at054': true, 'at055': true, 'at056': true, 'at057': true, 'at058': true, 'at059': true, 'at060': true, 'at061': true, 'at062': true, 'at063': true, 'at064': true, 'at065': true, 'at066': true, 'at067': true, 'at068': true, 'at069': true, 'at070': true, 'at071': true, 'at072': true, 'at074': true, 'at075': true, 'at076': true, 'at077': true, 'at078': true, 'at079': true, 'at080': true, 'at081': true, 'at082': true, 'at083': true, 'at084': true, 'at085': true, 'at086': true, 'at087': true, 'at088': true, 'at089': true, 'at090': true, 'at091': true, 'at092': true, 'at093': true, 'ta001': true, 'ta002': true, 'ta003': true, 'ta004': false, 'ta005': false, 'ta006': false, 'ta007': false, 'ta008': false, 'ta009': false, 'ta010': false, 'ta011': false, 'ta012': false, 'ta013': false, 'ta014': false, 'ta015': false, 'ta016': false, 'ta017': false, 'ta018': false, 'ta019': false, 'ta020': false, 'ta021': false, 'ta022': true, 'ta023': true, 'ta024': true, 'ta025': true, 'ta026': true, 'ta027': true, 'ta028': true, 'ta029': true, 'ta030': true, 'ta031': true, 'ta032': true, 'ta033': true, 'ta034': true, 'ta035': true, 'ta036': true, 'ta037': true, 'ta038': true, 'ta039': true, 'ta040': true, 'ta041': true, 'ta042': true, 'ta043': true, 'ta044': true, 'ta045': true, 'ta046': true, 'ta047': true, 'ta048': true, 'ta049': true, 'ta050': true, 'ta051': true, 'ta052': true, 'ta053': true, 'ta054': true, 'ta055': true, 'ta056': true, 'ta057': true, 'ta058': true, 'ta059': true, 'ta060': true, 'ta061': true, 'ta062': true, 'ta063': true, 'ta064': true, 'ta065': true},
      'answered': 544,
      'correct': 454,
      'daily': {_d(0): 52, _d(1): 38, _d(2): 61, _d(3): 24, _d(4): 45, _d(5): 31, _d(6): 57},
      'practiceDaily': {_d(0): 52, _d(1): 38},
      'due': {'tr083': [0, _d(0)], 'tr084': [0, _d(1)], 'tr085': [0, _d(2)], 'tr086': [0, _d(0)], 'tr087': [0, _d(1)], 'tr088': [0, _d(2)]},
      // Oldest first, newest last: addDeneme appends, so the last entry is the exam
      // the screens treat as the latest one. Each exam is the 50 questions the Deneme
      // screen advertises, split 23/12/9/6, and its d/y/b are the sums of its own
      // per-subject triplets, so no frame can contradict another.
      'denemeler': [
        {'date': '${_d(6)}T19:20:00.000', 'd': 28, 'y': 16, 'b': 6, 's': {'trafik': [13, 7, 3], 'ilkyardim': [7, 4, 1], 'aracteknigi': [5, 3, 1], 'adap': [3, 2, 1]}},
        {'date': '${_d(3)}T19:20:00.000', 'd': 37, 'y': 10, 'b': 3, 's': {'trafik': [17, 5, 1], 'ilkyardim': [9, 2, 1], 'aracteknigi': [7, 2, 0], 'adap': [4, 1, 1]}, 'm': 1},
        {'date': '${_d(1)}T19:20:00.000', 'd': 42, 'y': 7, 'b': 1, 's': {'trafik': [19, 3, 1], 'ilkyardim': [10, 2, 0], 'aracteknigi': [8, 1, 0], 'adap': [5, 1, 0]}, 'm': 2},
      ],
    }));
    await Future.any(<Future<void>>[
      app.main(),
      Future<void>.delayed(const Duration(seconds: 45)),
    ]);
    await pumpFor(t, 7000);

    // Read after the app is up, so the asset bundle is the running app's.
    await _loadFirstAidTopic();
    debugPrint('STEP notes topic=${_firstAidTopic.isEmpty ? '(none)' : _firstAidTopic}');

    for (var k = 0; k < 3; k++) {
      final Offset? c = closeIcon(t);
      if (c == null) break;
      debugPrint('STEP close');
      await t.tapAt(c);
      await pumpFor(t, 2000);
    }

    // ---- Phase 1: the shell's own destinations ------------------------------
    final int contractTabs = _screens.where((_Screen s) => s.how == _How.shellTab).length;
    List<Offset> tabs = navTargets(t);
    if (tabs.isEmpty) {
      // Nothing of the shell is in the tree: either it never built, or an
      // opaque route is on top of it. The two are fixed differently, so say
      // which one this is and try to get back before recording the failure. A
      // run that reports only "0 destinations" costs a whole capture to find
      // out what one line here answers.
      final int scaffolds = find.byType(Scaffold).evaluate().length;
      final int barriers = find.byType(ModalBarrier).evaluate().length;
      final List<String> seen = <String>[];
      for (final Element e in find.byType(Text).evaluate()) {
        final String line = (e.widget as Text).data ?? '';
        if (line.isNotEmpty) seen.add(line);
        if (seen.length == 6) break;
      }
      debugPrint('BACK shell: no destinations; scaffolds=$scaffolds '
          'barriers=$barriers top="${seen.join(' | ')}"');
      for (var i = 0; i < 3 && navTargets(t).isEmpty; i++) {
        await t.binding.handlePopRoute();
        await pumpFor(t, 1800);
      }
      tabs = navTargets(t);
      debugPrint('STEP tabs after back ${tabs.length}');
    }
    if (tabs.length < contractTabs) {
      // Recorded, not thrown. A broken shell must not cost the frames that do
      // not need it: the pushed routes still work without a tab bar, and a run
      // that dies here buys one sentence instead of a set and a miss list.
      failures.add('the shell: it offers ${tabs.length} destinations and the '
          'contract names $contractTabs, so ${contractTabs - tabs.length} tab '
          'screen(s) could not be photographed');
    }
    debugPrint('STEP tabs ${tabs.length}');

    for (final _Screen s in _screens.where((_Screen s) => s.how == _How.shellTab)) {
      final int i = s.tab!;
      if (i >= tabs.length) {
        failures.add('${s.id}: the shell has ${tabs.length} destinations, so '
            'destination ${i + 1} does not exist');
        continue;
      }
      try {
        await t.tapAt(tabs[i]);
        await pumpFor(t, 2200);
        await capture(s.id);
      } catch (err) {
        failures.add('${s.id}: ${err.toString().split('\n').first}');
      }
    }

    // ---- Phase 2: the home screen scrolled ----------------------------------
    for (final _Screen s in _screens.where((_Screen s) => s.how == _How.shellScroll)) {
      try {
        if (tabs.isEmpty) {
          throw StateError('the shell never resolved, so the home screen cannot be '
              'scrolled');
        }
        final Offset home = tabs.first;
        await t.tapAt(home);
        await pumpFor(t, 2000);
        final Finder sc = find.byType(Scrollable);
        var extent = 0.0;
        if (sc.evaluate().isNotEmpty) {
          try {
            extent = t.state<ScrollableState>(sc.first).position.maxScrollExtent;
          } catch (_) {
            extent = -1;
          }
        }
        if (extent == 0) {
          // The content genuinely fits on this device. Recorded rather than left
          // to look like a walker that stopped walking.
          debugPrint('NA ${s.id}: no scroll extent on this device');
          File('$dirPath/manifest.txt').writeAsStringSync(
              '- ${s.id}#0 not-applicable:no-scroll-extent\n',
              mode: FileMode.append);
          continue;
        }
        if (extent < 0) {
          throw StateError('could not read the scroll position on this device, so '
              'it cannot say whether this screen scrolls');
        }
        final double before = t.state<ScrollableState>(sc.first).position.pixels;
        await t.drag(sc.first, const Offset(0, -420));
        await pumpFor(t, 1500);
        final double after = t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;
        if (after == before) {
          throw StateError('the drag did not move the scrollable (before=$before '
              'after=$after); the walker never scrolled');
        }
        await capture(s.id);
      } catch (err) {
        failures.add('${s.id}: ${err.toString().split('\n').first}');
      }
    }

    // ---- Phase 3: the pushed routes ----------------------------------------
    // Each one is pushed onto the running app's own navigator, so it renders
    // inside the real AppScope, theme, locale and directionality. No tap, no
    // label, no geometry: the route is the app's own page widget.
    // Resolved once, so a tree with no navigator costs one named failure rather
    // than one per screen. When it does resolve, every route is still attempted.
    NavigatorState? nav;
    try {
      nav = rootNavigator(t);
    } catch (err) {
      failures.add('every pushed route: ${err.toString().split('\n').first}');
    }
    if (nav != null) {
      for (final _Screen s in _screens.where((_Screen s) => s.how == _How.route)) {
        try {
          nav.push(MaterialPageRoute<void>(builder: (BuildContext ctx) => s.build!(ctx)));
          await pumpFor(t, 2400);
          await capture(s.id);
          nav.popUntil((Route<dynamic> r) => r.isFirst);
          await pumpFor(t, 900);
        } catch (err) {
          failures.add('${s.id}: ${err.toString().split('\n').first}');
          try {
            rootNavigator(t).popUntil((Route<dynamic> r) => r.isFirst);
          } catch (_) {}
          await pumpFor(t, 600);
        }
      }
    }

    // ---- The verdict --------------------------------------------------------
    // Every named screen either produced a frame or is named in the failure.
    final List<String> expected = <String>[
      for (final _Screen s in _screens)
        if (s.how != _How.excluded) s.id,
    ];
    final List<String> missing = <String>[
      for (final String id in expected)
        if (!captured.contains(id)) id,
    ];
    debugPrint('CAPTURED ${captured.length} of ${expected.length}: ${captured.join(' ')}');
    if (failures.isNotEmpty) {
      throw StateError('${failures.length} named screen(s) were not captured: '
          '${failures.join(' | ')}');
    }
    if (missing.isNotEmpty) {
      throw StateError('the contract names ${expected.length} screens and this '
          'run captured ${captured.length}; missing: ${missing.join(' ')}');
    }

    // The frames and the manifest must agree before the walk ends: a frame with
    // no manifest row is a screen the guard cannot see, and a row with no frame
    // is a set the guard will refuse.
    final List<String> rows = File('$dirPath/manifest.txt')
        .readAsLinesSync()
        .where((String l) => l.trim().isNotEmpty && !l.startsWith('-'))
        .toList();
    final List<String> empty = <String>[
      for (final String l in rows)
        if (!File(l.split(' ').first).existsSync() || File(l.split(' ').first).lengthSync() == 0)
          l.split(' ').first,
    ];
    if (empty.isNotEmpty || rows.length != n) {
      throw StateError('the capture took $n frames but ${rows.length} manifest '
          'rows name ${empty.length} missing or empty files: ${empty.join(', ')}');
    }
    debugPrint('FLUSH ok frames=$n screens=${captured.length}');
    // No exit here. `exit(0)` inside the body ends the process before the test
    // reporter sees the test finish, and the runner then prints "No tests were
    // found. 0 tests passed" and fails the job even though every frame is on
    // disk. The job's alarm still bounds a walk that never returns.
  });
}
