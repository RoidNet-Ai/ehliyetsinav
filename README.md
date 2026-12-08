# Ehliyet Sınavı 2027 (ehliyetsinav)

Original practice app for the Turkish driving licence theory e-exam
(MEB MTSK e-sınav). On-device question practice; no store publishing or
workflows run from this repo.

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

- Google AdMob (banner, interstitial at natural pauses, app-open) with UMP
  consent; placeholder unit IDs in config until real ones land. Store text
  in every locale must disclose ads.
- RevenueCat purchases (iap_config.dart; RevenueCat has the same four products): pro_weekly, pro_monthly, pro_yearly (subscriptions, entitlement `pro`) and remove_ads (one-time, entitlement `no_ads`, ads only). There is no lifetime product. Free tier: all questions, 1 mock exam per day; Pro lifts the daily limit and removes ads.
- Firebase: firebase_core, firebase_analytics and firebase_crashlytics are in pubspec.yaml and android/app/google-services.json is present. lib/main.dart initialises Firebase only when built with --dart-define=FIREBASE_ENABLED=true; the CI release workflow does not pass that flag, so current CI builds do not start Firebase. If a build sets the flag, Analytics (app interactions, device/app identifiers) and Crashlytics (crash logs, device info) run.

## Data safety (Play Console declaration inputs)
- Declare as collected and shared with processors: AdMob (advertising ID, approximate location via IP, app interactions, diagnostics), RevenueCat (purchase history, user ID), and Firebase Analytics/Crashlytics if FIREBASE_ENABLED is ever set (app activity, diagnostics, device IDs). Data is encrypted in transit; no account; user data on device otherwise.
- Declare ads: yes (listing says so).

## Notes

- Package: see android/app. Independent study app; questions are original,
  not official exam material.

## RevenueCat keys
Public RevenueCat SDK keys (not secrets) are in `revenuecat.dart_defines.json`. Build with `flutter build ... --dart-define-from-file=revenuecat.dart_defines.json`; the code reads `RC_IOS_KEY` / `RC_ANDROID_KEY` via `String.fromEnvironment`. For CI, pass the same two values as dart-defines.
