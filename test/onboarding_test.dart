import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/core/theme/app_theme.dart';
import 'package:ehliyetsinav/core/services/pro_service.dart';
import 'package:ehliyetsinav/features/onboarding/onboarding_page.dart';

void main() {
  testWidgets('onboarding: three pages, last opens the paywall step', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    var done = false;
    // The last step asks the store for plans before it may open the paywall. A
    // widget test has no store, so the call would sit on its 5 second timeout and
    // the test would end with a live timer. Answer "no plans" instead: that is the
    // path a user with no store connection takes, and it is the one this test is
    // about. The override is cleared afterwards so it cannot leak into another test.
    ProService.offeringOverride = () async => null;
    addTearDown(() => ProService.offeringOverride = null);
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      AppScope(
        store: store,
        bank: QuestionBank(const []),
        child: MaterialApp(
          theme: AppTheme.build(Brightness.light),
          home: OnboardingPage(onDone: () => done = true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sınav gününe kadar planın hazır'), findsOneWidget);
    await tester.tap(find.text('İleri'));
    await tester.pumpAndSettle();
    expect(find.text('Konu konu çalış'), findsOneWidget);
    await tester.tap(find.text('İleri'));
    await tester.pumpAndSettle();
    expect(find.text('Denemelerle sınava hazırlan'), findsOneWidget);
    expect(find.text('Başla'), findsOneWidget);
    await tester.tap(find.text('Başla'));
    await tester.pumpAndSettle();
    // No store keys in tests: no paywall, straight to done.
    expect(done, isTrue);
  });
}
