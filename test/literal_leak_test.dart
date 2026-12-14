// A translated string must never appear in the source as a literal.
//
// The app draws Turkish, Arabic and English. When a screen writes the Turkish
// text directly instead of asking the table, a student whose phone is in Arabic
// gets a Turkish button. The store art found four of these; this check finds all
// of them and needs no render.
//
// The rule: if the table has a key whose value differs between two languages,
// that value may not appear as a literal in any other Dart file. A line that
// carries the same key in more than one language is a local language-keyed map
// rather than a hardcoded screen string, and is exempt.
//
// Two guard tests protect the check itself, because a check that cannot fail is
// worse than no check: a synthetic hardcoded literal must be reported, and a
// genuine language-keyed map must not be.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _table = RegExp(
  r'const (k\w+) = <String, String>\{(.*?)\n\};',
  dotAll: true,
);
final _entry = RegExp(r"'([^']+)':\s*'([^']*)'");

/// Parses every `const kXxx = <String, String>{...}` table out of [source].
Map<String, Map<String, String>> readTables(String source) {
  final out = <String, Map<String, String>>{};
  for (final m in _table.allMatches(source)) {
    final rows = <String, String>{};
    for (final e in _entry.allMatches(m.group(2)!)) {
      rows[e.group(1)!] = e.group(2)!;
    }
    out[m.group(1)!] = rows;
  }
  return out;
}

/// Values the table translates, mapped to their key. Values that are the same
/// in every language, or that carry a placeholder, are not worth reporting.
Map<String, String> translatedValues(Map<String, Map<String, String>> tables) {
  final out = <String, String>{};
  for (final table in tables.values) {
    for (final row in table.entries) {
      final values = tables.values
          .map((t) => t[row.key])
          .whereType<String>()
          .toSet();
      if (values.length < 2) continue;
      if (row.value.length < 4 || row.value.contains('{')) continue;
      out[row.value] = row.key;
    }
  }
  return out;
}

/// A literal only counts where a person reads it.
final RegExp _textPosition = RegExp(
  r'(Text\(|TextSpan\(|label:|title:|subtitle:|tooltip:|hintText:|helperText:|semanticLabel:)',
);

/// One line per hardcoded translation in [files] (path -> source).
List<String> findLeaks(
  Map<String, Map<String, String>> tables,
  Map<String, String> files,
) {
  final translated = translatedValues(tables);
  final leaks = <String>[];
  for (final file in files.entries) {
    final lines = file.value.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trimLeft().startsWith('//')) continue;
      // translated maps a VALUE to the KEY that owns it.
      for (final row in translated.entries) {
        final value = row.key;
        final key = row.value;
        // Only a literal in a user-visible text position counts. A string used
        // as a map key or a config constant ('points', an app name) is data.
        if (!_textPosition.hasMatch(line)) continue;
        if (!line.contains("'$value'")) continue;
        if (line.contains("'$key'")) continue; // a key, not a value
        // The same key in more than one language on this line means a local
        // language-keyed map, not a screen string.
        final siblings = tables.values
            .map((t) => t[key])
            .whereType<String>()
            .where((v) => v.length >= 4 && line.contains("'$v'"))
            .toSet();
        if (siblings.length > 1) continue;
        leaks.add('${file.key}:${i + 1}  $key -> $value');
      }
    }
  }
  return leaks;
}

const _sampleTable = '''
const kTr = <String, String>{
  'konular': 'Konular',
  'devam_et': 'Devam et',
  'marka': 'RoidNet',
};
const kAr = <String, String>{
  'konular': 'المواضيع',
  'devam_et': 'متابعة',
  'marka': 'RoidNet',
};
const kEn = <String, String>{
  'konular': 'Topics',
  'devam_et': 'Continue',
  'marka': 'RoidNet',
};
''';

void main() {
  test('the check fails on a hardcoded translation', () {
    final leaks = findLeaks(readTables(_sampleTable), {
      'lib/screen.dart': "Text('Konular'),\nText(tx.t('devam_et')),",
    });
    expect(leaks, hasLength(1), reason: 'the hardcoded Konular must be caught');
    expect(leaks.single, contains('konular'));
  });

  test('the check passes on a language-keyed map', () {
    final leaks = findLeaks(readTables(_sampleTable), {
      'lib/nav.dart':
          "const m = {AppLang.tr: 'Konular', "
          "AppLang.ar: 'المواضيع', AppLang.en: 'Topics'};",
    });
    expect(
      leaks,
      isEmpty,
      reason: 'a map that carries every language is not a leak',
    );
  });

  test('no screen hardcodes a string the table already translates', () {
    final stringsFile = File('lib/core/l10n/strings.dart');
    expect(
      stringsFile.existsSync(),
      isTrue,
      reason: 'the string table moved; point this test at it',
    );
    final tables = readTables(stringsFile.readAsStringSync());
    expect(
      tables,
      isNotEmpty,
      reason: 'no tables parsed out of the string file',
    );

    final files = <String, String>{};
    for (final f
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      if (f.path.endsWith('core/l10n/strings.dart')) continue;
      files[f.path] = f.readAsStringSync();
    }
    expect(files, isNotEmpty, reason: 'no Dart files found under lib');

    final leaks = findLeaks(tables, files);
    expect(
      leaks,
      isEmpty,
      reason:
          'these lines hardcode a string the table already translates:\n'
          '${leaks.join('\n')}',
    );
  });
}
