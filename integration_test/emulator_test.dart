// Real-device/emulator evidence test: core screens, per-section free tier
// open, paid content locked, subject selector labels intact in tr/en/ar.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/app.dart';
import 'package:ehliyetsinav/core/free_tier.dart';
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

  testWidgets('core screens + free open + paid locked + selectors',
      (t) async {
    SharedPreferences.setMockInitialValues(
        {'onboarded': true, 'pw_shown_first': true});
    final store = ProgressStore(await SharedPreferences.getInstance());
    final bank = await QuestionBank.load();

    // Per-section free tier: 35% capped at 100/section; rest stays paid.
    expect(FreeTier.freeQuestions(bank, Subject.trafik).length, 100);
    expect(FreeTier.freeQuestions(bank, Subject.ilkyardim).length, 68);
    expect(FreeTier.freeQuestions(bank, Subject.aracteknigi).length, 49);
    expect(FreeTier.freeQuestions(bank, Subject.adap).length, 35);
    for (final s in Subject.values) {
      expect(
          FreeTier.openOnly(bank, bank.ofSubject(s), isPro: false).length,
          lessThan(bank.ofSubject(s).length),
          reason: '${s.key} paid questions must stay locked without Pro');
    }

    await t.pumpWidget(EhliyetApp(store: store, bank: bank));
    await settle(t);
    expect(find.text('Ehliyet Sınavı 2027'), findsOneWidget);
    await binding.convertFlutterSurfaceToImage();
    await t.pump();
    await binding.takeScreenshot('01_home');

    // Topics: subject selector must show full labels, never broken words.
    await t.tap(find.byIcon(Icons.menu_book_outlined));
    await settle(t);
    expect(find.byType(SegmentedButton<Subject>), findsNothing);
    for (final label in [
      'Trafik ve Çevre',
      'İlk Yardım',
      'Araç Tekniği',
      'Trafik Adabı'
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    // Paid lock is visible and the free count is stated.
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
    expect(find.textContaining('100'), findsWidgets);
    await t.pump();
    await binding.takeScreenshot('02_topics_tr');

    // Free mixed practice opens a real quiz for a non-Pro user.
    await t.tap(find.byIcon(Icons.shuffle_rounded));
    await settle(t);
    expect(find.byType(QuizPage), findsOneWidget);
    expect(find.byType(OptionTile), findsWidgets);
    await t.tap(find.byType(OptionTile).first);
    await settle(t);
    expect(find.textContaining('Sonraki soru'), findsOneWidget);
    await t.pump();
    await binding.takeScreenshot('03_quiz_free');
    // Custom back button + exit-confirm dialog (answered one question).
    await t.tap(find.byType(IconButton).first);
    await settle(t);
    if (find.text('Çık').evaluate().isNotEmpty) {
      await t.tap(find.text('Çık'));
      await settle(t);
    }

    // Settings selectors in tr, then en, then ar.
    await t.tap(find.byIcon(Icons.settings_outlined));
    await settle(t);
    await t.scrollUntilVisible(find.text('Sistem'), 200);
    await settle(t);
    expect(find.text('Açık'), findsOneWidget);
    expect(find.text('Koyu'), findsOneWidget);
    await t.pump();
    await binding.takeScreenshot('04_settings_tr');

    await t.scrollUntilVisible(find.text('English'), 200);
    await t.tap(find.text('English'));
    await settle(t);
    await t.scrollUntilVisible(find.text('System'), -200);
    await settle(t);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    await t.pump();
    await binding.takeScreenshot('05_settings_en');

    await t.scrollUntilVisible(find.text('العربية'), 200);
    await t.tap(find.text('العربية'));
    await settle(t);
    await t.scrollUntilVisible(find.text('النظام'), -200);
    await settle(t);
    expect(find.text('فاتح'), findsOneWidget);
    expect(find.text('داكن'), findsOneWidget);
    await t.pump();
    await binding.takeScreenshot('06_settings_ar');
  });
}
