/// RevenueCat configuration.
///
/// This app's own RevenueCat public keys are built in (read from project
/// proj6304b707 on 2026-12-18). A public key is meant to ship inside the app:
/// it can only read this project's offerings, never the account. A build can
/// still override them with `--dart-define=RC_ANDROID_KEY=goog_xxx`, and an
/// empty define falls back to the built-in key instead of blanking it, so a
/// build from anywhere carries a working key. Empty still means purchases
/// disabled if the constants are ever removed.
class IAPConfig {
  IAPConfig._();

  static const String _androidDefine = String.fromEnvironment('RC_ANDROID_KEY');
  static const String _iosDefine = String.fromEnvironment('RC_IOS_KEY');
  static const String _androidBuiltIn = 'goog_YqCqJnZdCdyGiEPeaXUTIzXjTJl';
  static const String _iosBuiltIn = 'appl_UIuijuqneCbEVxsIYieNFpGIiHT';

  static const String rcAndroidKey = _androidDefine == ''
      ? _androidBuiltIn
      : _androidDefine;
  static const String rcIosKey = _iosDefine == '' ? _iosBuiltIn : _iosDefine;

  /// Subscriptions (weekly / monthly / yearly) unlock this entitlement.
  static const String entitlementPro = 'pro';

  /// One-time support-pack purchase unlocks this entitlement.
  static const String entitlementNoAds = 'no_ads';

  /// Offering ids (the RevenueCat dashboard owns contents and order).
  static const String offeringDefault = 'default';
  static const String offeringAdRemoval = 'ad_removal';

  /// One-time welcome discount shown when the first-open paywall is closed.
  /// Empty until configured in the RevenueCat dashboard; the app hides the
  /// offer instead of showing a fake price.
  static const String offeringWelcome = 'welcome';

  /// Product ids (prefix is the applicationId).
  static const String productPrefix = 'com.roidnet.ehliyetsinav';
  static const String proWeekly = '$productPrefix.pro_weekly';
  static const String proMonthly = '$productPrefix.pro_monthly';
  static const String proYearly = '$productPrefix.pro_yearly';

  /// One-time welcome discount yearly plan (offering [offeringWelcome]).
  /// Same entitlement and period as [proYearly], lower price.
  static const String proYearlyDiscount = '$productPrefix.pro_yrdisc';
  static const String removeAds = '$productPrefix.remove_ads';

  static bool get isConfigured =>
      rcAndroidKey.isNotEmpty || rcIosKey.isNotEmpty;

  static const String premiumStatusKey = 'is_premium';
  static const String noAdsStatusKey = 'no_ads';
}
