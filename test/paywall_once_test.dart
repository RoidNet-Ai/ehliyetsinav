// Regression: the purchase popup appeared twice on first launch, once
// during the onboarding steps (the shell's first-open timer fired under
// the intro pages) and again when the steps finished, with the welcome
// offer chained behind it. It must show exactly once, after the steps.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/app.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/services/pro_service.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/features/paywall/paywall_page.dart';

void main() {
  testWidgets('paywall shows once, after onboarding, never during it', (
    t,
  ) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final y = Package(
      'pro_yearly',
      PackageType.annual,
      StoreProduct('pro_yearly', 'd', 'pro_yearly', 4.99, r'$4.99', 'USD'),
      PresentedOfferingContext('default', null, null),
    );
    final offering = Offering('default', 'Pro', const {}, [y], annual: y);
    ProService.offeringOverride = () async => offering;
    addTearDown(() => ProService.offeringOverride = null);
    final store = ProgressStore(await SharedPreferences.getInstance());
    await t.pumpWidget(EhliyetApp(store: store, bank: QuestionBank(const [])));
    await t.pump();
    // Well past the shell's 1.5s first-open delay, still on the steps.
    await t.pump(const Duration(seconds: 3));
    expect(
      find.byType(PaywallPage),
      findsNothing,
      reason: 'no purchase popup during the onboarding steps',
    );
    await t.tap(find.text('İleri'));
    await t.pumpAndSettle();
    await t.tap(find.text('İleri'));
    await t.pumpAndSettle();
    expect(find.byType(PaywallPage), findsNothing);
    await t.tap(find.text('Başla'));
    await t.pumpAndSettle();
    expect(
      find.byType(PaywallPage),
      findsOneWidget,
      reason: 'exactly one purchase popup after the steps',
    );
    // Closing it goes straight to the app: no welcome popup behind it.
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pumpAndSettle();
    expect(
      find.byType(PaywallPage),
      findsNothing,
      reason: 'closing must not chain a second purchase popup',
    );
  });
}
