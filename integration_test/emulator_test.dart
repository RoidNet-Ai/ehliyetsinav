// Real-device/emulator evidence test: a fresh non-Pro user must SEE the
// free tier as open (home chips, positive section header, filled
// start-free button per topic, no closed-lock rows) and reach a free
// question in one tap, in Turkish and in Arabic. Paid remainder stays
// behind Pro (counts asserted below).
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/app.dart';
import 'package:ehliyetsinav/core/free_tier.dart';
import 'package:ehliyetsinav/core/l10n/strings.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/features/quiz/option_tile.dart';
import 'package:ehliyetsinav/features/quiz/quiz_page.dart';

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('free tier visibly open tr+ar, one tap to a free question',
      (t) async {
    SharedPreferences.setMockInitialValues(
        {'onboarded': true, 'pw_shown_first': true});
    final store = ProgressStore(await SharedPreferences.getInstance());
    final bank = await QuestionBank.load();

    // Per-section free tier: true 60%, no cap; rest stays paid.
    expect(FreeTier.freeQuestions(bank, Subject.trafik).length, 242);
    expect(FreeTier.freeQuestions(bank, Subject.ilkyardim).length, 117);
    expect(FreeTier.freeQuestions(bank, Subject.aracteknigi).length, 84);
    expect(FreeTier.freeQuestions(bank, Subject.adap).length, 60);
    for (final s in Subject.values) {
      expect(
          FreeTier.openOnly(bank, bank.ofSubject(s), isPro: false).length,
          lessThan(bank.ofSubject(s).length),
          reason: '${s.key} paid questions must stay locked without Pro');
    }

    await t.pumpWidget(EhliyetApp(store: store, bank: bank));
    await settle(t);
    await binding.convertFlutterSurfaceToImage();
    await t.pump();

    // --- Turkish home: free count chip on every section card.
    expect(find.text('242 ücretsiz soru açık'), findsWidgets);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    await binding.takeScreenshot('01_home_tr');
    await t.scrollUntilVisible(find.text('84 ücretsiz soru açık'), 200,
        scrollable: find.byType(Scrollable).first);
    await settle(t);
    expect(find.text('84 ücretsiz soru açık'), findsWidgets);

    // --- Turkish section: positive header, start-free buttons, no locks.
    await t.tap(find.text('Araç Tekniği').first);
    await settle(t);
    expect(find.textContaining('84 ücretsiz soru açık'), findsWidgets);
    expect(find.textContaining('kilitli'), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    await t.scrollUntilVisible(find.textContaining('Ücretsiz başla'), 200,
        scrollable: find.byType(Scrollable).last);
    await settle(t);
    expect(find.textContaining('Ücretsiz başla'), findsWidgets);
    await t.pump();
    await binding.takeScreenshot('02_section_tr');

    // One tap on the primary button opens free questions, no dialog.
    await t.tap(find.textContaining('Ücretsiz başla').first);
    await settle(t);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(QuizPage), findsOneWidget);
    await t.tap(find.byType(OptionTile).first);
    await settle(t);
    expect(find.textContaining('Sonraki soru'), findsOneWidget);
    await t.pump();
    await binding.takeScreenshot('03_quiz_free_tr');
    await t.tap(find.byType(IconButton).first);
    await settle(t);
    if (find.text('Çık').evaluate().isNotEmpty) {
      await t.tap(find.text('Çık'));
      await settle(t);
    }
    await t.tap(find.byType(IconButton).first); // back to home
    await settle(t);

    // --- Arabic: same path.
    await store.setLang(AppLang.ar);
    await settle(t);
    expect(find.text('242 سؤالاً مجانياً مفتوحاً'), findsWidgets);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    await t.pump();
    await binding.takeScreenshot('04_home_ar');

    await t.scrollUntilVisible(find.text('المرور والبيئة'), -200,
        scrollable: find.byType(Scrollable).first);
    await settle(t);
    await t.tap(find.text('المرور والبيئة').first);
    await settle(t);
    expect(find.textContaining('242 سؤالاً مجانياً مفتوحاً'), findsWidgets);
    expect(find.textContaining('مقفل'), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    await t.scrollUntilVisible(find.textContaining('ابدأ مجاناً'), 200,
        scrollable: find.byType(Scrollable).last);
    await settle(t);
    expect(find.textContaining('ابدأ مجاناً'), findsWidgets);
    await t.pump();
    await binding.takeScreenshot('05_section_ar');

    await t.tap(find.textContaining('ابدأ مجاناً').first);
    await settle(t);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(QuizPage), findsOneWidget);
    await t.tap(find.byType(OptionTile).first);
    await settle(t);
    expect(find.textContaining('السؤال التالي'), findsOneWidget);
    await t.pump();
    await binding.takeScreenshot('06_quiz_free_ar');
  });
}
