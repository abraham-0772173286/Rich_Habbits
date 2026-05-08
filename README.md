# SpendDifferent (Smart Budget)

Flutter + Firebase budgeting app to track income, expenses, savings progress,
and budget alerts with push notifications.

## Features

- Firebase Authentication (sign up, sign in, sign out)
- Transaction tracking (income and expense)
- Budget limits with progress bars per category
- Stats view by month (total income, total spent, category chart)
- In-app notifications and FCM push budget alerts
- Light and dark mode toggle

## Tech Stack

- Flutter (Dart)
- Firebase Authentication
- Cloud Firestore
- Firebase Cloud Functions (Node.js)
- Firebase Cloud Messaging (FCM)

## Local Setup

1. Install Flutter SDK and Firebase CLI.
2. Open project root and fetch dependencies:
   - `flutter pub get`
3. Install cloud function dependencies:
   - `cd functions`
   - `npm install`
4. Return to app root and run:
   - `flutter run`

## Firebase Deploy

Run from project root:

- `firebase login`
- `firebase use smart-budget-4d0ac`
- `firebase deploy --only firestore:rules`
- `firebase deploy --only functions`

## iOS Push Notifications (Required)

To receive push on iOS devices:

1. Download `GoogleService-Info.plist` from Firebase Console and place it in
   `ios/Runner/`.
2. In Xcode, enable:
   - Push Notifications capability
   - Background Modes > Remote notifications
3. In Firebase project settings, upload APNs auth key (`.p8`) for the iOS app.

## Production Readiness Checklist

- [ ] Replace debug signing with release signing keys in Android.
- [ ] Configure iOS signing and provisioning profiles.
- [ ] Verify Firestore rules deployment:
      `firebase deploy --only firestore:rules`
- [ ] Test push notifications on real Android and iOS devices.
- [ ] Increment app version in `pubspec.yaml` before release.
- [ ] Build release artifacts:
  - Android App Bundle: `flutter build appbundle --release`
  - iOS Release: `flutter build ios --release`
