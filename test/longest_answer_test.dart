import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

/// Guard: the correct option must not be the single longest option more often
/// than the bank's own chance level allows, or a test-taker can score by picking
/// the longest text. The inverse counts too: a bank where the key is never the
/// longest invites picking the shortest.
///
/// This replaced a flat "at most 45 percent of the bank, and at most 50 percent
/// per subject" rule on 2026-12-17. A fixed share ignores the bank's size and how
/// many rows even have a unique longest option, so it is both too loose on a
/// small subject and too tight on a large one. See judgeLengthCue below for the
/// band that replaced it.
void main() {
  final list = (jsonDecode(
    File('assets/data/questions.json').readAsStringSync(),
  ) as List).cast<Map<String, dynamic>>();

  test('the bank was read', () {
    expect(list, isNotEmpty);
    expect(list.first['options'], isA<List<dynamic>>());
  });

  test('no subject carries a length cue outside the fleet band', () {
    final banks = <String, List<dynamic>>{'all': list};
    for (final q in list) {
      banks.putIfAbsent(q['subject'] as String, () => <dynamic>[]).add(q);
    }
    final reds = <String>[];
    for (final e in banks.entries) {
      final line = judgeLengthCue(e.key, e.value, 'options', 'answer');
      // ignore: avoid_print
      print(line);
      if (line.startsWith('RED')) reds.add(line);
    }
    expect(reds, isEmpty, reason: reds.join('\n'));
  });

  test('the band bites in both directions', bandControls);
}

/// The fleet length-cue band, per bank, against that bank's own chance.
///
/// Chance is (rows where one option is strictly the longest / rows) / options,
/// not a fixed share of the bank: a row whose maximum is tied gives the key no
/// chance of being the unique longest, and a bank of a few dozen rows cannot be
/// held to the same rate as one of ten thousand. A bank is red when the key is
/// the unique longest more often than
/// max(1.5 x chance, chance + 3 standard errors) - material and outside noise
/// at that bank's size - or, when ties are rare, less often than
/// min(0.5 x chance, chance - 3 standard errors), the inverted cue.
///
/// Every row prints, so a knife-edge is visible rather than inferred. A bank
/// under thirty unique-maximum rows says SMALL and does not fail: at that size
/// the band is wider than any cue worth acting on.
String judgeLengthCue(
  String label,
  List<dynamic> rows,
  String optKey,
  String ansKey,
) {
  final n = rows.length;
  if (n == 0) return 'NO-CUE $label: no rows';
  final slots = ((rows.first as Map<String, dynamic>)[optKey] as List).length;
  var uniq = 0;
  var longest = 0;
  for (final raw in rows) {
    final q = raw as Map<String, dynamic>;
    final lens = [for (final c in q[optKey] as List) (c as String).length];
    final mx = lens.reduce((a, b) => a > b ? a : b);
    if (lens.where((l) => l == mx).length != 1) continue;
    uniq++;
    if (lens[q[ansKey] as int] == mx) longest++;
  }
  if (uniq == 0) {
    return 'NO-CUE $label: every row ties for longest, so there is no cue to '
        'measure';
  }
  final u = uniq / n;
  final chance = u / slots;
  final sd = math.sqrt(chance * (1 - chance) / n);
  final ceiling = math.max(1.5 * chance, chance + 3 * sd);
  final floor = math.min(0.5 * chance, chance - 3 * sd);
  final obs = longest / n;
  final mult = obs / chance;
  final line =
      '$label n=$n uniq=$uniq slots=$slots '
      'chance=${(chance * 100).toStringAsFixed(1)}% '
      'ceiling=${(ceiling * 100).toStringAsFixed(1)}% '
      'floor=${(floor * 100).toStringAsFixed(1)}% '
      'observed=${(obs * 100).toStringAsFixed(1)}% '
      '= ${mult.toStringAsFixed(2)}x chance';
  if (uniq < 30) return 'SMALL $line: too few unique-maximum rows to judge';
  if (obs > ceiling) return 'RED $line';
  if (u >= 0.5 && obs < floor) return 'RED-FLOOR $line';
  return 'PASS $line';
}

/// The band must bite in both directions, or it proves nothing about the banks
/// it just judged. These two synthetic banks go through the same function.
void bandControls() {
  final hot = [
    for (var i = 0; i < 60; i++)
      {
        'choices': ['a', 'b', 'c', 'dddddddd'],
        'answer': 3,
      },
  ];
  expect(
    judgeLengthCue('planted-longest', hot, 'choices', 'answer'),
    startsWith('RED '),
  );
  final cold = [
    for (var i = 0; i < 60; i++)
      {
        'choices': ['dddddddd', 'b', 'c', 'd'],
        'answer': 3,
      },
  ];
  expect(
    judgeLengthCue('planted-shortest', cold, 'choices', 'answer'),
    startsWith('RED-FLOOR '),
  );
}
