# Ehliyet Sınavı 2027 (ehliyetsinav)

Original practice app for the Turkish driving licence theory e-exam
(MEB MTSK e-sınav). On-device question practice; store publishing runs through the workflows in .github/workflows
(Play listings/images/upload, ios_publish, asc_iap_state), always
manual and never auto-submitted; see docs/store-readiness.md.

- 839 original questions (assets/data/questions.json): Trafik ve Çevre 404,
  İlk Yardım 195, Araç Tekniği 140, Trafik Adabı 100. Includes 30 animated
  scenario questions with TR/EN/AR text; the other 809 are Turkish.
- Mock exam (deneme): 50 questions in 45 minutes, distribution 23 Trafik ve
  Çevre / 12 İlk Yardım / 9 Araç Tekniği / 6 Trafik Adabı, pass at 70/100,
  matching the MEB e-Sınav Uygulama Kılavuzu 2026 (Tablo-1; hearing-impaired
  candidates get +15 minutes in the real exam). 20 numbered fixed mocks plus
  random mocks, each with 3 scenario questions.
- Per-option explanations, mistakes review, weak-topic stats, daily study
  plan, short Turkish study note per topic (assets/data/notes.json).

## Monetization (wired)

- Google AdMob (banner, interstitial at natural pauses, app-open, native,
  rewarded topic unlock) with UMP consent and, on iOS, an ATT prompt before
  the ad SDK starts. Real unit IDs come from CI secrets via --dart-define.
  Store text in every locale discloses ads.
- RevenueCat purchases (iap_config.dart; five products everywhere):
  pro_weekly, pro_monthly, pro_yearly and pro_yrdisc (welcome discount)
  subscriptions, entitlement `pro`; remove_ads one-time, entitlement
  `no_ads`. Any purchase removes all ads. Free tier: first 35% of every
  topic (capped at 100 questions per topic), 50 practice answers/day and
  1 mock exam/day; a rewarded ad unlocks 10 more questions in a topic for
  that day. Pro opens the full bank with no daily limit.
- Firebase: firebase_core, firebase_analytics and firebase_crashlytics are
  in pubspec.yaml with google-services.json / GoogleService-Info.plist.
  AppConfig.firebaseEnabled defaults to true, so release builds start
  Analytics (app interactions, device/app identifiers) and Crashlytics
  (crash logs, device info) unless built with
  --dart-define=FIREBASE_ENABLED=false.

## Data safety (Play Console declaration inputs)
- Declare as collected and shared with processors: AdMob (advertising ID, approximate location via IP, app interactions, diagnostics), RevenueCat (purchase history, user ID), and Firebase Analytics/Crashlytics (app activity, diagnostics, device IDs; enabled by default in release builds). Data is encrypted in transit; no account; user data on device otherwise. Full answers: docs/store-readiness.md.
- Declare ads: yes (listing says so).

## Notes

- Package: see android/app. Independent study app; questions are original,
  not official exam material.

## RevenueCat keys
Public RevenueCat SDK keys (not secrets) are in `revenuecat.dart_defines.json`. Build with `flutter build ... --dart-define-from-file=revenuecat.dart_defines.json`; the code reads `RC_IOS_KEY` / `RC_ANDROID_KEY` via `String.fromEnvironment`. For CI, pass the same two values as dart-defines.
