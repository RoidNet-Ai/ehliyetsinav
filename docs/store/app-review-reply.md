# App Review reply — Guideline 2.1 (Ehliyet Sinav 1.0.6 build 24)

## Exact text to paste in Resolution Center (attach the screen recording)

Hello App Review team,

Thank you for the request. A screen recording is attached showing the full flow from launch: onboarding, the home screen with the four exam sections, starting free practice and answering a question with its explanation, locked (paid) content, the paywall with all products and prices, and Settings including language. The same information below has also been added to the Notes field of the App Review Information section.

1. Screen recording: attached. It begins with launching the app and shows the typical user flow, including accessing paid content (locked questions open the paywall). The app has no account registration, login or account deletion, and no user-generated content, so those flows do not exist in the app.

2. Purpose and target audience: Ehliyet Sinav is a practice app for the Turkish driving licence theory exam (e-sinav). It contains 839 original practice questions with explanations, organised like the official syllabus: Traffic (404), First Aid (195), Vehicle Technique (140) and Traffic Etiquette/Adap (100), plus timed 50-question mock exams. Interface and questions are in Turkish, Arabic and English. The audience is driving licence candidates in Turkey, including Arabic-speaking residents who study in Arabic but sit the exam in Turkish. It solves the problem of finding realistic, explained practice in the candidate's own language, fully offline. 60% of every section is free (503 of 839 questions), so users can judge the content before paying.

3. Setup and access: No account or login exists; no demo credentials are needed. Launch the app, complete the short onboarding (language/theme), and the home screen shows the four sections with free question counts. Tap a section, then the green "Start free" button on any topic to practise; tapping an answer shows the explanation. Locked questions carry a lock icon and open the paywall. Bottom tabs: Topics, Mock Exam, Statistics, Settings (language can be changed in Settings). All content is bundled and works offline.

4. External services: Apple In-App Purchase for purchases; RevenueCat for subscription management and receipt validation only; Google AdMob with Google UMP consent and Apple's App Tracking Transparency prompt for ads (a rewarded ad unlocks 10 extra questions). No backend, no authentication, no AI service and no external data provider — the question bank is bundled and progress is stored on-device.

5. Regional differences: The app functions identically in all regions. The content is specific to the Turkish driving licence syllabus, as stated in the app name and description; the UI is offered in Turkish, Arabic and English everywhere. Prices are localised by the App Store.

6. Regulated industry / protected material: This is an independent study aid, not a government app. We are not affiliated with, endorsed by or acting for the Turkish Ministry of National Education (MEB) or any government body, and the app does not issue licences or official results. All 839 questions and explanations are original practice material written for this app, modelled on the public exam syllabus; no official exam questions, government logos or protected third-party material are used. This disclaimer appears in the App Store description.

7. In-App Purchases: Pro Weekly (USD 1.99/week), Pro Monthly (USD 3.99/month), Pro Yearly (USD 19.99/year) and Pro Yearly Discount (USD 14.99/year) are auto-renewable subscriptions unlocking all 839 questions, all mock exams and removing ads. Remove Ads (USD 4.99, non-consumable) removes banner/interstitial ads. Without purchase, 503 of 839 questions are free, with rewarded-ad unlocks of 10 questions at a time.

Please let us know if anything else is needed. Contact: +905510185488.

## Muhammad's steps (only these)

1. Record on iPhone (latest iOS), 60–90 seconds, following the shot list below — or attach the simulator MP4 we prepared (Apple asked for a physical device, so the iPhone recording is the safe option; the MP4 is the exact template).
2. In App Store Connect → App Review / Resolution Center for Ehliyet Sinav, paste the reply text above, attach the recording, send.
3. Press "Resubmit to App Review" if Apple shows it after the reply (version + products are already together in the same submission).

## Physical-device shot list (60–90s, one take)

- 0:00 Start screen recording, tap the Ehliyet Sinav icon (launch visible).
- 0:05 Onboarding: tap through the 3 intro pages (language/theme).
- 0:15 If the paywall appears, scroll it slowly so all plans/prices show, then close it (X).
- 0:25 Home: scroll once so the four sections and free counts are visible.
- 0:35 Tap Traffic section → tap the green "Start free" on the first topic.
- 0:45 Answer one question, wait for the explanation to show, tap Next, answer a second.
- 0:58 Back to the topic list; tap a locked question/topic so the paywall opens; scroll plans.
- 1:10 Close paywall, open Settings tab, show language options, switch language once.
- 1:20 Back to Home, stop recording.

## Simulator recording (prepared by Muse)

GitHub Actions workflow `ios-review-video.yml` records the same flow on the official macOS simulator (`simctl io recordVideo`) and uploads `ehliyet-review-simulator.mp4` as a run artifact. It is a simulator capture, not a physical device — attach as-is only if Muhammad accepts that risk; otherwise use it as the template for the iPhone take.
