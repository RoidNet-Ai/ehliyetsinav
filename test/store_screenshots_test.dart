// Store screenshots. Run locally with:
//   STORE_SHOTS=1 flutter test test/store_screenshots_test.dart
// Output: build/store_shots/tr/<n>.png at 1290x2796. Not part of CI.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ehliyetsinav/app.dart';
import 'package:ehliyetsinav/core/models/question.dart';
import 'package:ehliyetsinav/core/services/pro_service.dart';
import 'package:ehliyetsinav/core/store/progress_store.dart';
import 'package:ehliyetsinav/features/quiz/option_tile.dart';

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
    );
  }
  await loader.load();
}

void main() {
  testWidgets(
    'store screenshots',
    skip: Platform.environment['STORE_SHOTS'] == null,
    (tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'Ehliyet',
        packageName: 'com.roidnet.ehliyetsinav',
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '',
      );
      SharedPreferences.setMockInitialValues({'onboarded': true});
      final sdk =
          Platform.environment['FLUTTER_ROOT'] ??
          '${Platform.environment['HOME']}/flutter';
      await _font('MaterialIcons', [
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
      await _font('Barlow', [
        'assets/fonts/barlow/Barlow-Regular.ttf',
        'assets/fonts/barlow/Barlow-Bold.ttf',
      ]);
      await _font('Almarai', [
        'assets/fonts/almarai/Almarai-Regular.ttf',
        'assets/fonts/almarai/Almarai-Bold.ttf',
      ]);

      tester.view.physicalSize = const Size(1290, 2796);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final prefs = await SharedPreferences.getInstance();
      final store = ProgressStore(prefs);
      await ProService.init();
      final bank = (await tester.runAsync(() => QuestionBank.load()))!;
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: EhliyetApp(store: store, bank: bank),
        ),
      );

      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
      }

      var n = 0;
      var lang = 'tr';
      Future<void> shoot() async {
        n++;
        await settle();
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 3);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/store_shots/$lang/$n.png')
            ..createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }

      await tester.pump(const Duration(seconds: 1));
      await shoot(); // 1 home
      await tester.scrollUntilVisible(
        find.text('10 karışık soru çöz'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await settle();
      await tester.tap(find.text('10 karışık soru çöz'));
      await settle();
      await shoot(); // 2 quiz question
      await tester.tap(find.byType(OptionTile).first);
      await settle();
      await shoot(); // 3 answered
      await tester.binding.handlePopRoute();
      await settle();
      await tester.tap(find.text('Çık'));
      await settle();
      await tester.tap(find.text('Konular'));
      await settle();
      await shoot(); // 4 topics
      await tester.tap(find.text('Deneme'));
      await settle();
      await shoot(); // 5 mock exam
      await tester.tap(find.text('İstatistik'));
      await settle();
      await shoot(); // 6 stats
      await tester.tap(find.text('Ayarlar'));
      await settle();
      await shoot(); // 7 settings
      await tester.tap(find.text('Ana Sayfa'));
      await settle();
      await tester.scrollUntilVisible(
        find.text('10 karışık soru çöz'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await settle();
      await shoot(); // 8 home scrolled
    },
  );
}
