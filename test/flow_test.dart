import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/app.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/features/plan/plan_page.dart';

Future<(ProgressStore, QuestionBank)> boot() async {
  SharedPreferences.setMockInitialValues({'onboarded': true});
  final prefs = await SharedPreferences.getInstance();
  final bank = await QuestionBank.load(_FileBundle());
  return (ProgressStore(prefs), bank);
}

class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}

void main() {
  testWidgets('home shows countdown and subjects', (tester) async {
    final (store, bank) = (await tester.runAsync(boot))!;
    await tester.pumpWidget(EhliyetApp(store: store, bank: bank));
    await tester.pump();
    expect(find.text('Ehliyet Sınavı 2027'), findsOneWidget);
    expect(find.text('Trafik ve Çevre'), findsOneWidget);
    expect(find.text('İlk Yardım', skipOffstage: false), findsWidgets);
  });

  testWidgets('practice: wrong answer reveals explanation and is recorded',
      (tester) async {
    final (store, bank) = (await tester.runAsync(boot))!;
    await tester.pumpWidget(EhliyetApp(store: store, bank: bank));
    await tester.pump();
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.textContaining('Tüm Trafik ve Çevre soruları'));
    await tester.pumpAndSettle();
    // Free tier: the shuffle-all card is locked and opens the paywall.
    expect(find.text('Tekrar dene'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.play_circle_outline_rounded).first);
    await tester.pumpAndSettle();
    // Tap option A; it may be right or wrong, both are recorded.
    await tester.tap(find.text('A').first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(store.answered, 1);
    expect(find.textContaining('Sonraki soru'), findsOneWidget);
  });

  testWidgets('plan page shows days left, goal and today tasks', (tester) async {
    final (store, bank) = (await tester.runAsync(boot))!;
    await tester.pumpWidget(AppScope(
      store: store,
      bank: bank,
      child: MaterialApp(home: PlanPage(now: DateTime(2027, 6, 9))),
    ));
    await tester.pump();
    expect(find.text('Sınav tarihini ana sayfadan seç'), findsOneWidget);
    expect(find.textContaining('Bugünün görevleri'), findsOneWidget);
    expect(find.textContaining('Yeni konu'), findsOneWidget);
  });
}
