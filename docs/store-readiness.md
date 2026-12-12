# Store readiness — ehliyetsinav

Prepared 2026-12-12. Submission stays a separate step after the owner's
Telegram APK test; nothing here submits or releases to production.

## Products (must match in code, Play, Apple, RevenueCat)

| Product | Type | Play base/US | Entitlement | Offering |
|---|---|---|---|---|
| com.roidnet.ehliyetsinav.pro_weekly | subscription 1 week | $1.99 | pro (+no_ads) | default $rc_weekly |
| com.roidnet.ehliyetsinav.pro_monthly | subscription 1 month | $3.99 | pro (+no_ads) | default $rc_monthly |
| com.roidnet.ehliyetsinav.pro_yearly | subscription 1 year | $19.99 | pro (+no_ads) | default $rc_annual |
| com.roidnet.ehliyetsinav.pro_yrdisc | subscription 1 year, welcome | $14.99 US | pro (+no_ads) | welcome $rc_annual |
| com.roidnet.ehliyetsinav.remove_ads | one-time non-consumable | $4.99 | no_ads | ad_removal $rc_lifetime |

Free tier (Muhammad's exception for this app, 2026-12-12): a true 60% of
every section, no cap — trafik 242/404, ilkyardim 117/195,
aracteknigi 84/140, adap 60/100, 503/839 free, 336 paid;
50 practice answers/day, 1 mock/day, with ads. A rewarded ad unlocks
10 more questions in a topic for that day (max 3 videos/topic/day and
at most 40% of the topic's paid questions).

## Google Play

- Listing text + images in repo: fastlane/metadata/android/{tr-TR,en-US,ar}
  (title/short/full, feature graphic 1024x500, 8 phone screenshots 1080x1920).
  Upload: play_listings.yml and play_images.yml; verify: play_images_state.yml.
- Internal track had 1.0.1 (17); next upload must be above code 17
  (repo is 1.0.5+21). Production is empty until the owner approves.
- Data Safety answers (declare collected, shared with processors,
  encrypted in transit, no account, deletion not applicable/no account):
  - Device or other IDs: collected + shared (AdMob advertising ID,
    Firebase Analytics/Crashlytics, RevenueCat) — advertising, analytics,
    app functionality.
  - Approximate location: collected + shared (IP-based, AdMob/Firebase)
    — advertising, analytics.
  - App interactions / in-app search: collected + shared (Analytics,
    AdMob) — analytics, advertising, app functionality.
  - Crash logs + diagnostics: collected + shared (Crashlytics, AdMob)
    — app functionality, analytics.
  - Purchase history + user IDs: collected + shared (RevenueCat)
    — app functionality.
  - Ads: yes, contains ads. Target audience: 18+ / not designed for
    children (driving licence candidates).
- Content rating questionnaire notes: educational quiz, no violence,
  no sexual content, no gambling, no user-generated content, no sharing
  of location, digital purchases yes, ads yes. Expected: Everyone / 3+.

## Apple App Store

- Listing text in repo: fastlane/metadata/ios/{tr,en-US,ar-SA}
  (name/subtitle/keywords/promo/description/release notes/URLs).
  Screenshots: store/frames/apple/{tr,en,ar} 1290x2796 (APP_IPHONE_67), 8 each.
  Upload: ios_publish.yml (manual, dry_run first, never submits).
  Products: asc_iap_state.yml inspect/apply (never submits).
- PrivacyInfo.xcprivacy ships in the app bundle; ATT prompt runs before
  the ad SDK on iOS.
- App Privacy answers (mirror PrivacyInfo): Tracking yes (Device ID for
  third-party advertising, ATT-gated). Data linked to user: none (no
  account). Data not linked: Device ID, Purchase History, Product
  Interaction, Crash Data, Performance Data, Other Diagnostic Data.
- Age rating notes: no objectionable content; unrestricted web access no;
  gambling no. Expected 4+.
- Category suggestion: Education (primary), Reference (secondary).

## RevenueCat

Project Ehliyetsinav (proj6304b707): Play app + App Store app for
com.roidnet.ehliyetsinav, entitlements pro/no_ads, offerings
default/ad_removal/welcome. Store credentials are pushed from CI secrets
by the manual revenuecat_credentials.yml workflow (RevenueCat REST API v2):
ASC API key, In-App Purchase (subscription) key, and the Play
service-account JSON if its flag is ever false. The workflow re-reads and
prints the *_configured flags; secret values are never logged. Vendor
number is pushed too once the ASC_VENDOR_NUMBER org secret exists.

## Pricing (competitor study 2026-12-12, best value, both stores aligned)

Direct ehliyet competitors: weekly $0.99-2.99, monthly $1.99-5.99
(median ~$3.99), yearly $19.99-24.99, one-time full access $3.99-7.49,
lifetime $29.99; banks of 1,000-6,000 questions, several fully free.
Ours: 839 original explained questions, 4 sections, mock exams,
tr/ar/en UI, offline, 503 free (60%). Prices set via
store_pricing_contacts.yml: weekly $1.99, monthly $3.99, yearly $19.99,
welcome yearly $14.99, remove_ads $4.99 (USD base, regional prices from
each store's conversion/equalization). Contact phone +90 551 018 54 88;
privacy https://roidnet.com/links/app-privacy.html; terms
https://roidnet.com/links/app-terms.html.
