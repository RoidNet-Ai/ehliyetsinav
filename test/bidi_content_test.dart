import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/core/l10n/strings.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/core/theme/app_theme.dart';
import 'package:ehliyetsinav/features/quiz/results_page.dart';

/// LRI and PDI: the pair that keeps a left-to-right run in its own order
/// inside a right-to-left line. Without it the bidi algorithm treats
/// "1 / 10" as two number islands and the paragraph puts them back to front.
const _lri = '\u2066';
const _pdi = '\u2069';

bool _isolated(String s) => s.contains(_lri) && s.contains(_pdi);

String _strip(String s) => s.replaceAll(_lri, '').replaceAll(_pdi, '');

Question _q(int i) => Question(
  id: 'q$i',
  subject: Subject.trafik,
  topic: 'Konu',
  text: 'Soru $i',
  options: const ['A secenegi', 'B secenegi', 'C secenegi', 'D secenegi'],
  answer: 0,
  explanation: 'Aciklama $i',
  optionExplanations: const ['x', 'y', 'z', 'w'],
);

void main() {
  test(
    'the Arabic counter isolates the pair, so 1 / 10 cannot draw as 10 / 1',
    () {
      // The predicate has to be able to fail, or a green line below proves
      // nothing: this is the string that shipped, and it is not isolated.
      expect(_isolated('السؤال 1 / 10'), isFalse);
      final ar = S(AppLang.ar).f('soru_sayaci', {'i': '1', 't': '10'});
      expect(_isolated(ar), isTrue, reason: 'counter was: $ar');
      expect(ar.contains('1 / 10'), isTrue, reason: 'counter was: $ar');
      expect(ar.contains('10 / 1'), isFalse, reason: 'counter was: $ar');
    },
  );

  testWidgets('the results card draws 7 / 10 for 7 right, 2 wrong, 1 blank', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'app_lang': 'ar'});
    final store = ProgressStore(await SharedPreferences.getInstance());
    final qs = List<Question>.generate(10, _q);
    // Asymmetric on purpose: no digit here is the reverse of another, so a
    // card that drew the fraction back to front reads 10 / 7 and fails.
    final chosen = <int, int>{};
    for (var i = 0; i < 7; i++) {
      chosen[i] = 0;
    }
    chosen[7] = 1;
    chosen[8] = 2;
    await tester.pumpWidget(
      AppScope(
        store: store,
        bank: QuestionBank(const []),
        child: MaterialApp(
          theme: AppTheme.build(Brightness.light),
          home: ResultsPage(
            title: 'Deneme',
            questions: qs,
            chosen: chosen,
            exam: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final shown = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data ?? '')
        .toList();
    final score = shown.where((s) => _strip(s) == '7 / 10').toList();
    expect(score, hasLength(1), reason: 'score texts on the card: $shown');
    expect(
      _isolated(score.single),
      isTrue,
      reason: 'the score is not isolated: ${score.single.codeUnits}',
    );
    // 7 right, 2 wrong, 1 blank: the counts row has to agree with the fraction.
    for (final n in ['7', '2', '1']) {
      expect(shown.contains(n), isTrue, reason: 'count $n missing from $shown');
    }
  });
}
