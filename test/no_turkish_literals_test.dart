import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:ehliyetsinav/core/l10n/strings.dart';

/// The interface reads every word from the table in lib/core/l10n/strings.dart.
///
/// Under the localisation decision the *content* stays Turkish on purpose:
/// the question bank, the notes and the glossary are Turkish, and three
/// answer markers have to match Turkish answer text inside that bank. Those
/// files are exempt below, by name, and nothing else is: a Turkish word that
/// reaches a screen has to come from the table.
const _exempt = <String, String>{
  'assets/data/questions.json': 'the question bank is Turkish by design',
  'assets/data/notes.json': 'the notes are Turkish by design',
  'lib/core/content/glossary_tr.dart': 'the glossary is Turkish by design',
  'lib/core/answer_layout.dart':
      'these markers match Turkish answer text inside the question bank',
  'lib/core/config/app_config.dart':
      'the product name, the same in every language',
};

final _turkishLetter = RegExp(r'[çğıöşüÇĞİÖŞÜ]');
final _literal = RegExp(r"""(['"])((?:\\.|(?!\1).){2,})\1""");

/// Every Turkish literal in [source], as (line number, literal).
List<(int, String)> turkishLiterals(String source) {
  final out = <(int, String)>[];
  final lines = source.split('\n');
  for (var i = 0; i < lines.length; i++) {
    for (final m in _literal.allMatches(lines[i])) {
      final text = m.group(2)!;
      if (text.startsWith('package:') || text.startsWith('assets/')) continue;
      if (_turkishLetter.hasMatch(text)) out.add((i + 1, text));
    }
  }
  return out;
}

void main() {
  test('no Turkish literal in the app outside the table', () {
    final root = Directory('lib');
    expect(root.existsSync(), isTrue);
    final offenders = <String>[];
    for (final f in root.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final rel = f.path.replaceAll('\\', '/');
      if (rel == 'lib/core/l10n/strings.dart') continue;
      if (_exempt.containsKey(rel)) continue;
      for (final (line, text) in turkishLiterals(f.readAsStringSync())) {
        offenders.add('$rel:$line  $text');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'Turkish text belongs in lib/core/l10n/strings.dart:\n'
          '${offenders.join('\n')}',
    );
  });

  test('the exempt set is exactly the five files decided on', () {
    // Pinned on purpose: a sixth exemption has to be a deliberate edit to this
    // list, with its reason, in a diff a reviewer can see.
    expect(_exempt.keys.toSet(), {
      'assets/data/questions.json',
      'assets/data/notes.json',
      'lib/core/content/glossary_tr.dart',
      'lib/core/answer_layout.dart',
      'lib/core/config/app_config.dart',
    });
    for (final e in _exempt.entries) {
      expect(e.value.trim(), isNotEmpty, reason: '${e.key} has no reason');
    }
  });

  test('every exempt file still exists', () {
    for (final path in _exempt.keys) {
      expect(
        File(path).existsSync(),
        isTrue,
        reason: '$path is exempt but gone',
      );
    }
  });

  test('the guard sees a Turkish literal in a widget', () {
    // Proves the scan above can fail: this is the same detector run over a
    // widget-shaped source with one Turkish word in it.
    const widget = "Text('Ayarları kaydet'),";
    expect(turkishLiterals(widget), isNotEmpty);
    expect(
      turkishLiterals("Text(AppScope.sOf(context).t('ayarlar')),"),
      isEmpty,
    );
  });

  test('no table value carries a backslash from a bad escape', () {
    // The byte-identity audit found one: 'Pro\'yu gör' had been written with a
    // doubled backslash, which renders a stray character on screen.
    final maps = <String, Map<String, String>>{
      'kTr': kTr,
      'kAr': kAr,
      'kEn': kEn,
      'kTrFmt': kTrFmt,
      'kArFmt': kArFmt,
      'kEnFmt': kEnFmt,
    };
    final bad = <String>[];
    for (final e in maps.entries) {
      for (final v in e.value.entries) {
        if (v.value.contains('\\')) bad.add('${e.key}[${v.key}] = ${v.value}');
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });
}
