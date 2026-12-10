import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
// The app builds its widgets from package:material_ui, a re-hosted copy of the
// material library with its own Scaffold, InkWell, NavigationBar and the rest. A
// walker importing flutter/material.dart gets classes the app never builds, so
// every byType below finds nothing and falls back to pixels: that is how the
// Arabic tab walk came to treat the leftmost target as home in every repo.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ehliyetsinav/app.dart';
import 'package:ehliyetsinav/main.dart' as app;
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';

Future<void> pumpFor(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

const _go = [
  'next', 'continue', 'start', 'get started', 'begin', 'done', "let's go", 'ok', 'got it', 'accept',
  'ileri', 'i\u0307leri', 'devam', 'ba\u015fla', 'basla', 'bitti', 'tamam', 'kabul',
  '\u0627\u0644\u062a\u0627\u0644\u064a', '\u0645\u062a\u0627\u0628\u0639\u0629', '\u0627\u0628\u062f\u0623', '\u062a\u0645', '\u0645\u0648\u0627\u0641\u0642',
];

List<Offset> bottomIcons(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  final res = <Offset>[];
  for (final e in find.byType(Icon).evaluate()) {
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy > size.height * 0.86 && c.dy < size.height - 4) res.add(c);
    } catch (_) {}
  }
  res.sort((a, b) => a.dx.compareTo(b.dx));
  final out = <Offset>[];
  for (final o in res) {
    if (out.isEmpty || (o.dx - out.last.dx).abs() > 20) out.add(o);
  }
  return out;
}

// The shell's own tab bar, found by widget type: a card chevron sitting in the
// same bottom strip is never mistaken for a tab. Falls back to the pixel
// heuristic when an app builds its bar some other way.
// Destination order in the widget tree is the logical order: index 0 is home
// in every locale. This used to sort the centres by dx and call the leftmost
// tab home. In an RTL shell the leftmost destination is the LAST one, usually
// settings, so the reset tap and the home scroll photographed settings and
// called it home.
List<Offset> navTargets(WidgetTester t) {
  final res = <Offset>[];
  for (final bar in find.byType(NavigationBar).evaluate()) {
    for (final e in find.descendant(of: find.byElementPredicate((x) => x == bar), matching: find.byType(NavigationDestination)).evaluate()) {
      try { res.add(t.getCenter(find.byElementPredicate((x) => x == e))); } catch (_) {}
    }
  }
  if (res.length >= 2) return res;
  final fb = navBar(t);
  // The pixel fallback is ordered left to right, which in RTL is the reverse of
  // the logical order, so flip it back.
  return _rtlShell(t) ? fb.reversed.toList() : fb;
}

bool _rtlShell(WidgetTester t) {
  final els = find.byType(Scaffold).evaluate().toList();
  if (els.isEmpty) return false;
  return Directionality.of(els.first) == TextDirection.rtl;
}

Offset? goButton(WidgetTester t) {
  Offset? best;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim().toLowerCase();
    if (s.isEmpty) continue;
    if (!(_go.contains(s) || _go.any((k) => k.length > 3 && s.startsWith(k)) || s.startsWith('start ') || s.startsWith('ba\u015fla') || s.startsWith('\u0627\u0628\u062f\u0623'))) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (best == null || c.dy > best.dy) best = c;
    } catch (_) {}
  }
  if (best != null) return best;
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? '').trim().toLowerCase();
    if (s.isEmpty || s == 'back' || s == 'skip' || s == 'geri' || s.startsWith('skip')) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy > size.height * 0.85 && c.dy < size.height - 4 && (best == null || c.dx > best.dx)) best = c;
    } catch (_) {}
  }
  return best;
}

Offset? closeIcon(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  for (final e in find.byType(Icon).evaluate()) {
    final w = e.widget as Icon;
    if (w.icon != Icons.close && w.icon != Icons.cancel) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.25 && (best == null || c.dy < best.dy)) best = c;
    } catch (_) {}
  }
  return best;
}

String pageSig(WidgetTester t) {
  final parts = <String>[];
  for (final e in find.byType(Text).evaluate().take(40)) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
    if (s.isNotEmpty) parts.add(s);
  }
  return parts.join('|');
}

List<Offset> navBar(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  final pts = <Offset>[];
  for (final e in find.byType(Icon).evaluate()) {
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy > size.height * 0.78) pts.add(c);
    } catch (_) {}
  }
  if (pts.length < 2) return const [];
  final buckets = <List<Offset>>[];
  for (final p in pts) {
    var placed = false;
    for (final b in buckets) {
      if ((b.first.dy - p.dy).abs() < 14) {
        b.add(p);
        placed = true;
        break;
      }
    }
    if (!placed) buckets.add(<Offset>[p]);
  }
  buckets.removeWhere((b) => b.length < 2);
  if (buckets.isEmpty) return const [];
  buckets.sort((a, b) {
    final c = b.length.compareTo(a.length);
    if (c != 0) return c;
    return b.first.dy.compareTo(a.first.dy);
  });
  final row = buckets.first;
  row.sort((a, b) => a.dx.compareTo(b.dx));
  final out = <Offset>[];
  for (final o in row) {
    if (out.isEmpty || (o.dx - out.last.dx).abs() > 30) out.add(o);
  }
  return out.length >= 2 ? out : const [];
}

Offset? midRow(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  var bestD = 1e9;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? '').trim();
    if (s.length < 4) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.22 || c.dy > size.height * 0.85) continue;
      final d = (c.dy - size.height * 0.5).abs();
      if (d < bestD) {
        bestD = d;
        best = c;
      }
    } catch (_) {}
  }
  return best;
}


// The shell's own tab, found by its icon inside the bottom strip. The topic rows
// carry the same book icon in the content area, so the strip is what tells them
// apart.
Offset? navIconOf(WidgetTester t, IconData icon) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  for (final e in find.byType(Icon).evaluate()) {
    final w = e.widget as Icon;
    if (w.icon != icon) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy > size.height * 0.86) return c;
    } catch (_) {}
  }
  return null;
}

// A subject card on the Konular tab, matched on a fragment of its label so the
// dotted capital in "İlk Yardım" cannot break the match.
Offset? subjectCard(WidgetTester t, String fragment) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim().toLowerCase();
    if (!s.contains(fragment)) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.12 || c.dy > size.height * 0.9) continue;
      return c;
    } catch (_) {}
  }
  return null;
}

// The book icon of a first-aid topic row. Which topics are first aid is read
// from the app's own notes file, not from a list kept here, so a renamed topic
// cannot leave this step hunting for a row that no longer exists under that
// name. First aid is the subject whose notes screen carries the disclaimer.
Future<Offset?> firstAidBookIcon(WidgetTester t) async {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Set<String> names;
  try {
    final raw = await rootBundle.loadString('assets/data/notes.json');
    final m = jsonDecode(raw) as Map<String, dynamic>;
    names = {
      for (final e in m.entries)
        if ((e.value as Map<String, dynamic>)['subject'] == 'ilkyardim') e.key
    };
  } catch (err) {
    debugPrint('NOTE notes: could not read the notes file ($err)');
    return null;
  }
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
    if (!names.contains(s)) continue;
    Offset? row;
    try { row = t.getCenter(find.byElementPredicate((x) => x == e)); } catch (_) { continue; }
    Offset? best;
    var bestD = 1e9;
    for (final ie in find.byType(Icon).evaluate()) {
      final iw = ie.widget as Icon;
      if (iw.icon != Icons.menu_book_rounded) continue;
      Offset? ic;
      try { ic = t.getCenter(find.byElementPredicate((x) => x == ie)); } catch (_) { continue; }
      if (ic.dy > size.height * 0.86) continue;
      final d = (ic.dy - row.dy).abs();
      if (d < bestD) { bestD = d; best = ic; }
    }
    if (best != null && bestD < 60) return best;
  }
  return null;
}

const _cta = [
  'mock exam', 'exam simulator', 'full exam', 'practice test', 'deneme s\u0131nav\u0131',
  'quick', 'flashcards', 'quiz', 'study plan', '\u00e7al\u0131\u015fma plan\u0131',
];

Offset? ctaButton(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? '').trim().toLowerCase();
    if (s.isEmpty) continue;
    if (!_cta.any((k) => s.contains(k))) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.15 || c.dy > size.height * 0.9) continue;
      if (best == null || c.dy < best.dy) best = c;
    } catch (_) {}
  }
  return best;
}

// A control of the app's own, found by the words it shows. Used where the label
// is the only stable thing about it.
Offset? labelTap(WidgetTester t, List<String> labels) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim().toLowerCase();
    if (s.isEmpty || !labels.any((k) => s.contains(k))) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.1 || c.dy > size.height * 0.92) continue;
      return c;
    } catch (_) {}
  }
  return null;
}

// An answer option of the quiz: each one is an InkWell inside an OptionTile, so
// the topmost one below the question is the first option.
Offset? firstOption(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  for (final e in find.byType(InkWell).evaluate()) {
    try {
      final f = find.byElementPredicate((x) => x == e);
      final c = t.getCenter(f);
      // By the tile's own height, not a fraction of the screen: an option sits
      // wherever the question ends, and a fixed fraction missed every option on
      // the phone passes.
      final box = t.getSize(f);
      if (box.height < 44 || box.height > 200) continue;
      if (c.dy < size.height * 0.06 || c.dy > size.height * 0.96) continue;
      if (best == null || c.dy < best.dy) best = c;
    } catch (_) {}
  }
  return best;
}

// The quiz's Next button: a FilledButton in the bottom bar, so the lowest one.
Offset? bottomButton(WidgetTester t) {
  Offset? best;
  for (final e in find.byType(FilledButton).evaluate()) {
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (best == null || c.dy > best.dy) best = c;
    } catch (_) {}
  }
  return best;
}

// The result page carries its own title, so the walker looks for that word
// instead of for a layout.
bool resultsShown(WidgetTester t) {
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim().toLowerCase();
    if (s.contains('sonu\u00e7')) return true;
  }
  return false;
}

void main() {
  final b = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('store shots', (t) async {
    const dirPath = String.fromEnvironment('SHOT_DIR', defaultValue: '/tmp/shots/x');
    const shotLang = String.fromEnvironment('SHOT_LANG', defaultValue: 'en');
    // Refuse a language this build cannot draw, instead of seeding a value the
    // store throws away and photographing Turkish chrome under another locale's
    // name, which is how the ar and en sets came out wrong.
    const shotLangs = {'tr', 'ar', 'en'};
    if (!shotLangs.contains(shotLang)) {
      throw ArgumentError('SHOT_LANG=$shotLang is not a language this app draws; use tr, ar or en');
    }
    Directory(dirPath).createSync(recursive: true);
    // flutter_test checks that the test left ErrorWidget.builder alone, and the
    // app sets it in main(). Save it here and put it back when the test ends.
    final savedErrorBuilder = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = savedErrorBuilder);
    // A retried run writes into the same directory; start from an empty manifest
    // so no screen id is recorded twice.
    File('$dirPath/manifest.txt').writeAsStringSync('');
    var n = 0;
    // Frames already captured in this pass, by their bytes. Two shots that
    // produce the same image are the same screen however the widget tree got
    // there, so the second is dropped instead of being written under a new id.
    final capturedBytes = <List<int>>[];
    var shotCalls = 0;
    bool sameAsEarlier(List<int> bytes) {
      for (final prev in capturedBytes) {
        if (prev.length != bytes.length) continue;
        var same = true;
        for (var i = 0; i < bytes.length; i++) {
          if (prev[i] != bytes[i]) { same = false; break; }
        }
        if (same) return true;
      }
      return false;
    }

    Future<bool> shot(String label) async {
      // A screenshot taken too early can return the previous surface, so an
      // image that repeats an earlier frame is retried before it is dropped.
      for (var attempt = 0; attempt < 3; attempt++) {
        await b.convertFlutterSurfaceToImage();
        await t.pump();
        final bytes = await b.takeScreenshot('s${shotCalls++}');
        if (sameAsEarlier(bytes)) {
          debugPrint('SKIP $label: identical to an earlier frame (try ${attempt + 1})');
          await pumpFor(t, 800);
          continue;
        }
        capturedBytes.add(bytes);
        final p = '$dirPath/${(++n).toString().padLeft(2, '0')}.png';
        File(p).writeAsBytesSync(bytes);
        // The guard reads this: which screen each file is.
        File('$dirPath/manifest.txt').writeAsStringSync('$p $label#$n' + '\n', mode: FileMode.append);
        debugPrint('SHOT $n $label');
        return true;
      }
      return false;
    }

    // Screens already photographed. A screen captured under one id is never
    // photographed again under another, so a tap that lands in a nested flow
    // cannot fill the set with the same screen under different names.
    // The screen's text signature is a hint, not the decision: a screen whose
    // texts repeat is still photographed, and the image comparison above drops
    // it only when the pixels really are the same. Deciding on the text alone
    // skipped real screens and missed repeats at the same time.
    final seen = <String>{};
    Future<bool> shotScreen(String label) async {
      if (!seen.add(pageSig(t))) {
        debugPrint('NOTE $label: same text signature as an earlier screen');
      }
      return shot(label);
    }
    final sp = await SharedPreferences.getInstance();
    // Fixture: a plausible used device, for screenshots only. Never runs in a real install.
    final _n = DateTime.now();
    String _d(int ago) {
      final x = _n.subtract(Duration(days: ago));
      return '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    }
    await sp.setBool('onboarded', true);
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
    await Future.any([app.main(), Future<void>.delayed(const Duration(seconds: 45))]);
    await pumpFor(t, 7000);

    for (var k = 0; k < 3; k++) {
      final c = closeIcon(t);
      if (c == null) break;
      debugPrint('STEP close');
      await t.tapAt(c);
      await pumpFor(t, 2000);
    }

    var steps = 0;
    while (steps < 12 && navBar(t).length < 2) {
      final p = goButton(t);
      if (p == null) break;
      debugPrint('STEP go $steps');
      await t.tapAt(p);
      await pumpFor(t, 2500);
      steps++;
    }
    await shotScreen('main');
    final tabs = navTargets(t);
    // The tab loop is only meaningful on the home screen. If onboarding never
    // finished, fail here instead of photographing the same screen four times.
    if (tabs.length < 2) {
      throw StateError('home screen not reached: ${tabs.length} tabs after onboarding');
    }
    debugPrint('STEP tabs ${tabs.length}');
    final home = tabs.first;
    var tabNo = 0;
    for (final p in tabs) {
      if (n >= 9) break;
      // Back to the home tab before every tab shot: a tap that lands in a nested
      // flow would otherwise leave the next tab shot photographing that flow.
      await t.tapAt(home);
      await pumpFor(t, 1500);
      await t.tapAt(p);
      await pumpFor(t, 2500);
      if (navTargets(t).length < 2) {
        // That tap opened a nested flow instead of switching tabs. Back out so
        // the next shot is not taken inside it.
        debugPrint('BACK tab${tabNo + 1}: left the shell');
        await t.binding.handlePopRoute();
        await pumpFor(t, 1500);
        continue;
      }
      if (await shotScreen('tab${tabNo + 1}')) tabNo++;
    }
    await t.tapAt(home);
    await pumpFor(t, 2000);
    if (n < 9) {
      // The notes screen hangs off the book icon on a topic row, which the tab
      // loop never opens. It is walked on a first-aid row because that is the
      // row whose notes carry the disclaimer banner.
      final konular = navIconOf(t, Icons.menu_book_outlined) ??
          navIconOf(t, Icons.menu_book_rounded);
      if (konular == null) {
        debugPrint('NOTE notes: the shell shows no Konular tab, so the notes screen is not reached');
      } else {
        await t.tapAt(konular);
        await pumpFor(t, 2500);
        // The Konular tab lists subjects, not topics; the notes screen hangs off
        // a topic row inside a subject. First aid is the subject whose notes
        // carry the disclaimer banner.
        final subj = subjectCard(t, 'yard');
        if (subj != null) {
          debugPrint('STEP subject');
          await t.tapAt(subj);
          await pumpFor(t, 2500);
        } else {
          debugPrint('NOTE notes: no first-aid subject card on the Konular tab');
        }
        var book = await firstAidBookIcon(t);
        for (var i = 0; i < 10 && book == null; i++) {
          final list = find.byType(Scrollable);
          if (list.evaluate().isEmpty) break;
          await t.drag(list.first, const Offset(0, -380));
          await pumpFor(t, 900);
          book = await firstAidBookIcon(t);
        }
        if (book == null) {
          debugPrint('NOTE notes: no first-aid topic row was reached after scrolling the list');
        } else {
          debugPrint('STEP notes');
          await t.tapAt(book);
          await pumpFor(t, 2500);
          await shotScreen('notes');
          await t.binding.handlePopRoute();
          await pumpFor(t, 1500);
        }
        await t.tapAt(home);
        await pumpFor(t, 2000);
      }
    }
    final sc = find.byType(Scrollable);
    var extent = 0.0;
    var before = 0.0;
    if (sc.evaluate().isNotEmpty) {
      try {
        final st = t.state<ScrollableState>(sc.first);
        extent = st.position.maxScrollExtent;
        before = st.position.pixels;
      } catch (_) {
        extent = -1;
      }
    }
    debugPrint('SCROLL extent=$extent before=$before');
    if (extent == 0) {
      // The content genuinely fits on this device. That is the only honest
      // reason to have no scroll screen, and it is recorded rather than left
      // to look like a walker that stopped walking.
      debugPrint('NA scroll: no scroll extent on this device');
      File('$dirPath/manifest.txt')
          .writeAsStringSync('- scroll#0 not-applicable:no-scroll-extent\n', mode: FileMode.append);
    } else if (extent < 0) {
      throw StateError('the capture could not read the scroll position on this device, so it '
          'cannot say whether this screen scrolls');
    } else if (n < 9) {
      await t.drag(sc.first, const Offset(0, -420));
      await pumpFor(t, 1500);
      var after = before;
      try {
        after = t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;
      } catch (_) {}
      debugPrint('SCROLL extent=$extent before=$before after=$after');
      if (after == before) {
        throw StateError('the scroll drag did not move the scrollable: extent=$extent '
            'before=$before after=$after; the walker never scrolled, so this is a walker '
            'defect and not a screen this device cannot produce');
      }
      if (!await shotScreen('scroll')) {
        throw StateError('the scrollable moved from $before to $after but the frame is '
            'identical to one already taken; a pinned header or a stuck scrollable');
      }
    }
    if (n < 9) {
      final cta = ctaButton(t);
      if (cta != null) {
        debugPrint('STEP cta');
        await t.tapAt(cta);
        await pumpFor(t, 3000);
        await shotScreen('cta');
      }
    }
    if (n < 9) {
      final row = midRow(t);
      if (row != null) {
        debugPrint('STEP row');
        await t.tapAt(row);
        await pumpFor(t, 2500);
        await shotScreen('detail');
      }
    }

    // A question answered and the round's result page. The tab loop and the row
    // step never enter the quiz, and these are screens of their own.
    if (n < 9) {
      for (var i = 0; i < 3 && navTargets(t).length < 2; i++) {
        await t.binding.handlePopRoute();
        await pumpFor(t, 1200);
      }
      final nav = navTargets(t);
      if (nav.isNotEmpty) {
        await t.tapAt(nav.first);
        await pumpFor(t, 2000);
      }
      final start = labelTap(t, const ['kar\u0131\u015f\u0131k soru']);
      if (start == null) {
        debugPrint('NOTE answer: no mixed-question button on the home screen');
      } else {
        debugPrint('STEP answer');
        await t.tapAt(start);
        await pumpFor(t, 3000);
        final opt = firstOption(t);
        if (opt == null) {
          debugPrint('NOTE answer: the quiz showed no option to tap');
        } else {
          await t.tapAt(opt);
          await pumpFor(t, 2000);
          await shotScreen('answer');
          var done = false;
          for (var q = 0; q < 16 && !done; q++) {
            final o = firstOption(t);
            if (o != null) {
              await t.tapAt(o);
              await pumpFor(t, 1000);
            }
            final next = bottomButton(t);
            if (next == null) break;
            await t.tapAt(next);
            await pumpFor(t, 1300);
            done = resultsShown(t);
          }
          if (done) {
            debugPrint('STEP results');
            await shotScreen('results');
          } else {
            debugPrint('NOTE results: the round did not reach its result page');
          }
        }
      }
    }

    // Leave the app on its shell, then prove the frames are on disk and exit. The
    // walk ending on a pushed route leaves flutter_test waiting for the app, and on
    // some apps that wait never returns: two passes finished their walk and the job
    // still died at its limit. Every frame is written by then, so the capture ends
    // here, and only after the manifest and the files agree.
    for (var i = 0; i < 4 && navTargets(t).length < 2; i++) {
      await t.binding.handlePopRoute();
      await pumpFor(t, 800);
    }
    final rows = File('$dirPath/manifest.txt')
        .readAsLinesSync()
        .where((l) => l.trim().isNotEmpty && !l.startsWith('-'))
        .toList();
    final missing = rows
        .map((l) => l.split(' ').first)
        .where((p) => !File(p).existsSync() || File(p).lengthSync() == 0)
        .toList();
    if (missing.isNotEmpty || rows.length != n) {
      throw StateError('the capture took $n frames but ${rows.length} manifest rows '
          'name ${missing.length} missing or empty files: ${missing.join(", ")}');
    }
    debugPrint('FLUSH ok frames=$n');
    exit(0);
  });
}
