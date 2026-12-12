import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;

import 'ad_config.dart';
import 'iap_config.dart';

/// Unified app configuration. App metadata and external links live here.
class AppConfig {
  AppConfig._();

  static const String appName = 'Ehliyet Sınavı 2027';
  static const String packageName = 'com.roidnet.ehliyetsinav';

  static String get packageSuffix =>
      packageName.replaceFirst('com.roidnet.', '');

  /// Free tier, per SECTION (subject), not per topic and not whole-app:
  /// 35% of each section's questions, rounded and capped at
  /// [freeQuestionsPerSection] open questions per section. Pro opens the
  /// full bank with no daily limit.
  static const int freeQuestionsPerSection = 100;

  /// Questions a free user may open in a section of [n] questions: 35% of
  /// the section, rounded to the nearest question and capped at
  /// [freeQuestionsPerSection]. Integer arithmetic on purpose:
  /// (n * 0.35).round() turns 10 into 3, because 0.35 is stored as
  /// 0.34999... and 3.5 rounds down.
  static int freeCountForSection(int n) {
    if (n <= 0) return 0;
    final c = (n * 35 + 50) ~/ 100;
    return c < freeQuestionsPerSection ? c : freeQuestionsPerSection;
  }

  /// Daily practice cap for free users: 50 = one full MEB e-sinav.
  static const int freePracticePerDay = 50;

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
  static const String supportPhone = '+90 551 018 54 88';
  static String get whatsapp =>
      'https://wa.me/963933025098?utm_source=$packageSuffix';
  static const String developerName = 'RoidNet';
  static const String mebUrl = 'https://www.meb.gov.tr';

  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';

  /// App Store Connect app id (verified via ASC API 2026-12-12).
  static const String appStoreId = '6844226726';

  static String get appStoreUrl =>
      'https://apps.apple.com/app/id$appStoreId';

  /// The store link for the platform the app is running on.
  static String get storeUrl =>
      defaultTargetPlatform == TargetPlatform.iOS ? appStoreUrl : playStoreUrl;

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static const bool isReligiousApp = false;
  static const String feedbackCollection = 'feedback';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String whatsappNumber = '+963933025098';
  static const String contactPhone = '+90 551 018 54 88';
  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final waName = appName;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($waName) وأرغب في الاستفسار عن خدمات تطوير تطبيقات مخصصة.'
        : 'Hello, I am coming from ($waName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }
}
