import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ehliyetsinav/app.dart';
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

void main() {
  final b = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('store shots', (t) async {
    const dirPath = String.fromEnvironment('SHOT_DIR', defaultValue: '/tmp/shots/x');
    Directory(dirPath).createSync(recursive: true);
    var n = 0;
    Future<void> shot(String label) async {
      await b.convertFlutterSurfaceToImage();
      await t.pump();
      final bytes = await b.takeScreenshot('s$n');
      final p = '$dirPath/${(++n).toString().padLeft(2, '0')}.png';
      File(p).writeAsBytesSync(bytes);
      debugPrint('SHOT $n $label');
    }

    final sp = await SharedPreferences.getInstance();
    // Fixture: a plausible used device, for screenshots only. Never runs in a real install.
    final _n = DateTime.now();
    String _d(int ago) {
      final x = _n.subtract(Duration(days: ago));
      return '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    }
    await sp.setBool('onboarded', true);
    await sp.setInt('daily_goal', 20);
    await sp.setString('exam_date', _d(-21));
    await sp.setString('progress_v1', jsonEncode({
      'last': {'tr001': true, 'tr002': true, 'tr003': true, 'tr004': true, 'tr005': true, 'tr006': true, 'tr007': true, 'tr008': true, 'tr009': true, 'tr010': true, 'tr011': true, 'tr012': true, 'iy001': true, 'iy002': true, 'iy003': true, 'iy004': true, 'iy005': true, 'iy006': true, 'iy007': true, 'iy008': true, 'iy009': true, 'iy010': true, 'iy011': true, 'iy012': true, 'at001': true, 'at002': true, 'at003': true, 'at004': true, 'at005': true, 'at006': true, 'at007': true, 'at008': true, 'at009': true, 'at010': true, 'at011': true, 'at012': true, 'ta001': false, 'ta002': false, 'ta003': false, 'ta004': false, 'ta005': false, 'ta006': false, 'ta007': false, 'ta008': false},
      'answered': 44,
      'correct': 36,
      'daily': {_d(0): 22, _d(1): 18, _d(2): 27, _d(3): 14, _d(4): 21, _d(5): 16, _d(6): 25},
      'practiceDaily': {_d(0): 22, _d(1): 18},
      'due': {'ta001': [0, _d(0)], 'ta002': [0, _d(1)], 'ta003': [0, _d(2)], 'ta004': [0, _d(0)], 'ta005': [0, _d(1)]},
      'denemeler': [
        {'date': '${_d(1)}T19:20:00.000', 'd': 58, 'y': 8, 'b': 0, 's': {'trafik': [16, 2, 0], 'ilkyardim': [14, 2, 0], 'aracteknigi': [14, 2, 0], 'adap': [14, 2, 0]}, 'm': 4},
        {'date': '${_d(3)}T19:20:00.000', 'd': 51, 'y': 12, 'b': 4, 's': {'trafik': [15, 3, 1], 'ilkyardim': [12, 3, 1], 'aracteknigi': [12, 3, 1], 'adap': [12, 3, 1]}, 'm': 3},
        {'date': '${_d(6)}T19:20:00.000', 'd': 44, 'y': 16, 'b': 4, 's': {'trafik': [11, 4, 1], 'ilkyardim': [11, 4, 1], 'aracteknigi': [11, 4, 1], 'adap': [11, 4, 1]}},
      ],
    }));
    final bank = await QuestionBank.load();
    runApp(EhliyetApp(store: ProgressStore(sp), bank: bank));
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
    await shot('main');
    var sig = pageSig(t);
    final tabs = navBar(t);
    debugPrint('STEP tabs ${tabs.length}');
    for (final p in tabs) {
      if (n >= 6) break;
      await t.tapAt(p);
      await pumpFor(t, 2500);
      final s2 = pageSig(t);
      if (s2 == sig) {
        debugPrint('STEP tab unchanged');
        continue;
      }
      sig = s2;
      await shot('tab');
    }
    if (tabs.isNotEmpty) {
      await t.tapAt(tabs.first);
      await pumpFor(t, 2000);
    }
    final sc = find.byType(Scrollable);
    if (sc.evaluate().isNotEmpty && n < 6) {
      await t.drag(sc.first, const Offset(0, -420));
      await pumpFor(t, 1500);
      final s3 = pageSig(t);
      if (s3 != sig) {
        sig = s3;
        await shot('scroll');
      }
    }
    if (n < 6) {
      final cta = ctaButton(t);
      if (cta != null) {
        debugPrint('STEP cta');
        await t.tapAt(cta);
        await pumpFor(t, 3000);
        if (pageSig(t) != sig) {
          sig = pageSig(t);
          await shot('cta');
        }
      }
    }
    if (n < 6) {
      final row = midRow(t);
      if (row != null) {
        debugPrint('STEP row');
        await t.tapAt(row);
        await pumpFor(t, 2500);
        if (pageSig(t) != sig) await shot('detail');
      }
    }
  });
}
