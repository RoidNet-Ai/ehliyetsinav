import 'ad_config.dart';
import 'iap_config.dart';

/// Unified app configuration. App metadata and external links live here.
class AppConfig {
  AppConfig._();

  static const String appName = 'Ehliyet Sınavı 2027';
  static const String packageName = 'com.roidnet.ehliyetsinav';

  static String get packageSuffix =>
      packageName.replaceFirst('com.roidnet.', '');

  /// Free tier: a taste of every topic plus a daily practice cap. Pro opens
  /// the full bank with no daily limit.
  static const int freeQuestionsPerTopic = 20;
  static const int freePracticePerDay = 25;

  // Feature flags. Ads and purchases are configured by the owner later.
  // Ads need real units (release) or test units (debug); purchases need
  // RC keys; Firebase needs the owner's config files. All guarded at runtime.
  static bool get adsEnabled => AdConfig.anyUnitConfigured;
  static bool get iapEnabled => IAPConfig.isConfigured;
  static const bool firebaseEnabled =
      bool.fromEnvironment('FIREBASE_ENABLED', defaultValue: true); // project roidnet-ai-2

  // The MEB e-sinav has no single national date: each candidate gets a
  // personal appointment, so the countdown always uses the date the user
  // enters by hand (see features/settings/exam_date_flow.dart).

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';

  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';
  static const String mebUrl = 'https://www.meb.gov.tr';

  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';
}
