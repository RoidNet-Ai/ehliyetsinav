// Regression for "all questions look locked": a fresh non-Pro user in
// Arabic must SEE the free tier as open on home, in the section, and on
// every topic card, and one tap on the primary button must open a free
// question that can be answered. No closed-lock icon may dominate.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/app.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/features/quiz/option_tile.dart';
import 'package:ehliyetsinav/features/quiz/quiz_page.dart';

class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  testWidgets('arabic non-pro: home -> section -> topic -> free question', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final (store, bank) = (await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({
        'onboarded': true,
        'pw_shown_first': true,
        'app_lang': 'ar',
      });
      final prefs = await SharedPreferences.getInstance();
      return (ProgressStore(prefs), await QuestionBank.load(_FileBundle()));
    }))!;

    await tester.pumpWidget(EhliyetApp(store: store, bank: bank));
    await settle(tester);

    // Home: every section card states its open free count.
    expect(find.text('242 سؤالاً مجانياً مفتوحاً'), findsWidgets);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsNothing);

    // Section page: positive header, no lock row on topic cards, and a
    // clear filled start-free button per topic.
    // The section name carries the official Turkish term on Arabic screens, so
    // the label is matched by its Arabic part rather than by exact text.
    await tester.tap(find.textContaining('المرور والبيئة').first);
    await settle(tester);
    expect(find.textContaining('242 سؤالاً مجانياً مفتوحاً'), findsWidgets);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    expect(find.textContaining('مقفل'), findsNothing);
    final startFree = find.textContaining('ابدأ مجاناً');
    expect(startFree, findsWidgets);

    // One tap opens the free questions directly: no dialog in between.
    await tester.tap(startFree.first);
    await settle(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(QuizPage), findsOneWidget);
    expect(find.byType(OptionTile), findsWidgets);
    await tester.tap(find.byType(OptionTile).first);
    await settle(tester);
    expect(store.answered, 1);
    expect(find.textContaining('السؤال التالي'), findsOneWidget);
  });

  testWidgets('turkish non-pro: topic card tap starts free, no dialog', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final (store, bank) = (await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({
        'onboarded': true,
        'pw_shown_first': true,
      });
      final prefs = await SharedPreferences.getInstance();
      return (ProgressStore(prefs), await QuestionBank.load(_FileBundle()));
    }))!;

    await tester.pumpWidget(EhliyetApp(store: store, bank: bank));
    await settle(tester);
    expect(find.text('242 ücretsiz soru açık'), findsWidgets);
    expect(find.text('84 ücretsiz soru açık'), findsWidgets);

    await tester.tap(find.text('Araç Tekniği').first);
    await settle(tester);
    expect(find.textContaining('84 ücretsiz soru açık'), findsWidgets);
    expect(find.textContaining('kilitli'), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);

    // Tapping the card body (topic title) starts the free set directly.
    await tester.tap(find.textContaining('Motor').first);
    await settle(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(QuizPage), findsOneWidget);
  });
}
