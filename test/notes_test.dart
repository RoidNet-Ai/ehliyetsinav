import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'every non-scenario topic has 3-6 notes taken from its own explanations',
    () {
      final q = jsonDecode(
        File('assets/data/questions.json').readAsStringSync(),
      ) as List;
      final n = jsonDecode(
        File('assets/data/notes.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final topics = {
        for (final x in q.cast<Map<String, dynamic>>())
          if (x['topic'] != 'Senaryo') x['topic'] as String,
      };
      expect(n.keys.toSet(), topics);
      for (final t in topics) {
        final pts = List<String>.from((n[t] as Map)['points'] as List);
        expect(pts.length, inInclusiveRange(3, 6), reason: t);
        final ex = {
          for (final x in q.cast<Map<String, dynamic>>())
            if (x['topic'] == t) (x['explanation'] as String).trim(),
        };
        for (final p in pts) {
          expect(ex.contains(p), isTrue, reason: '$t: $p');
        }
      }
    },
  );
}
