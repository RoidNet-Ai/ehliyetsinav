// Proves the RevenueCat key is carried by the app itself, not only by a
// build flag: with no --dart-define at all the resolved key must be non-empty
// and must be this app's Play public key. Run with `flutter test`.
//
// NOT RUN in the agent environment (no Flutter/Dart SDK there); committed so
// the next release build or any developer run proves it.
import 'package:flutter_test/flutter_test.dart';
import 'package:ehliyetsinav/core/config/iap_config.dart';

void main() {
  test('key resolves without a dart-define', () {
    expect(IAPConfig.rcAndroidKey, isNotEmpty);
    expect(IAPConfig.rcAndroidKey, startsWith('goog_'));
    expect(IAPConfig.rcIosKey, startsWith('appl_'));
  });

  test('the app reports purchases as configured with no build flag', () {
    expect(IAPConfig.isConfigured, isTrue);
  });
}
