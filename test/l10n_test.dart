import 'package:flutter_test/flutter_test.dart';

import 'package:ehliyetsinav/core/l10n/strings.dart';

/// Every language must say the same thing, with the same numbers in it.
/// A translation that drops a placeholder is a sentence that lost its count,
/// and it shows up in the UI as a missing number rather than as a failed build,
/// so the table is checked here instead.
Set<String> _placeholders(String s) =>
    RegExp(r'\{(\w+)\}').allMatches(s).map((m) => m.group(1)!).toSet();

void main() {
  test('Arabic and English only carry keys Turkish already has', () {
    expect(
      kAr.keys.every(kTr.containsKey),
      isTrue,
      reason: 'kAr has a key with no Turkish text behind it',
    );
    expect(
      kEn.keys.every(kTr.containsKey),
      isTrue,
      reason: 'kEn has a key with no Turkish text behind it',
    );
  });

  test('formatted lines keep the same placeholders in every language', () {
    for (final entry in kTrFmt.entries) {
      final want = _placeholders(entry.value);
      for (final table in [kArFmt, kEnFmt]) {
        if (!table.containsKey(entry.key)) continue;
        expect(
          _placeholders(table[entry.key]!),
          want,
          reason: '${entry.key} lost or gained a placeholder',
        );
      }
    }
  });

  test('a placeholder is filled, and an unfilled one stays visible', () {
    const s = S(AppLang.en);
    expect(s.f('soru_sayaci', {'i': '3', 't': '50'}), 'Question 3 / 50');
    expect(s.f('soru_sayaci', {'i': '3'}), contains('{t}'));
  });

  test(
    'every language falls back to Turkish rather than to an empty label',
    () {
      expect(const S(AppLang.ar).t('no_such_key'), 'no_such_key');
      expect(const S(AppLang.tr).t('ayarlar'), 'Ayarlar');
      expect(const S(AppLang.en).t('ayarlar'), 'Settings');
      expect(const S(AppLang.ar).t('ayarlar'), 'الإعدادات');
    },
  );
}
