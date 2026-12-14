import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/core/content/glossary_tr.dart';
import 'package:ehliyetsinav/features/plan/readiness.dart';

Question q(String id, Subject s) => Question(
  id: id,
  subject: s,
  topic: 't',
  text: 'x',
  options: const ['a', 'b', 'c', 'd'],
  answer: 0,
  explanation: '',
  optionExplanations: const [],
);

void main() {
  test(
    'readiness is 0 before any answer and rises with correct answers',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = ProgressStore(await SharedPreferences.getInstance());
      final bank = QuestionBank([
        q('1', Subject.trafik),
        q('2', Subject.trafik),
        q('3', Subject.ilkyardim),
        q('4', Subject.ilkyardim),
      ]);
      expect(readinessOf(store, bank).percent, 0);
      await store.record('1', true);
      await store.record('3', true);
      await store.record('4', true);
      final r = readinessOf(store, bank);
      expect(r.bySubject[Subject.trafik], 50);
      expect(r.bySubject[Subject.ilkyardim], 100);
      expect(r.percent, 75);
      expect(r.weakest, Subject.trafik);
      await store.record('4', false);
      expect(readinessOf(store, bank).percent, 50);
    },
  );

  test('glossary has enough unique terms', () {
    final terms = kGlossary.map((e) => e.$1).toSet();
    expect(terms.length, kGlossary.length);
    expect(kGlossary.length, greaterThanOrEqualTo(24));
  });
}
