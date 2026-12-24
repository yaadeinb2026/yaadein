# Yaadein

Flutter phone sign-in using Firebase Authentication SMS verification. The current phone input supports Indian mobile numbers only and applies a fixed `+91` country code.

## Firebase setup

1. Create a Firebase project and register Android (`com.yaadein.yaadein`), iOS (`com.yaadein.yaadein`), and/or web apps in it.
2. In Firebase Console, enable **Authentication → Sign-in method → Phone**. For Android, add the app's SHA-1 and SHA-256 fingerprints. For iOS, configure APNs for phone-auth verification. For web, add the app's authorized domain under **Authentication → Settings → Authorized domains**; add `localhost` when developing locally. Web uses `signInWithPhoneNumber`, which runs Firebase's reCAPTCHA verification (including its v2 fallback when Enterprise initialization is unavailable).
3. The client options for the `yaadein-d3465` Firebase project are configured in `lib/firebase_options.dart` for Android, iOS, and web. These Firebase client settings identify the project and are not server credentials; no `--dart-define` flags are needed to run the app.

If you use a different Firebase project, register the platform apps there and update `lib/firebase_options.dart` with that project's generated client options. Keep Phone sign-in enabled and complete the platform-specific verification setup above.

## User profiles

After phone verification, first-time users must provide their name; the verified mobile number is saved as their account number. Flat, society, state, country, pincode, date of birth, gender, photo, and email are optional. Profile data is stored in the signed-in user's `users/{uid}` Firestore document; photos are uploaded to that user's Firebase Storage folder.

After login, the main screen has **Lost & Found** and **Health** tabs. Each tab stores that user's rows in Firestore; use **Add row** or tap a row's edit affordance to open its in-tab form. The name/profile action at the top opens a profile-only view with edit and logout actions.

Before running profile setup, enable Cloud Firestore and create its default database in the Firebase Console, enable Firebase Storage and create the project's default bucket, then deploy the included owner-only rules from this repository:

```powershell
firebase deploy --only firestore:rules,storage
```

Firestore database location is selected when the database is created and cannot be changed later. Review the location and applicable privacy requirements before creating it. iOS photo selection also uses the photo-library permission string included in `ios/Runner/Info.plist`.

## Development

```shell
flutter pub get
flutter analyze
flutter test
```

On native platforms Firebase sends the SMS and verifies the returned credential (including supported Android automatic verification). On web, Firebase uses its reCAPTCHA flow. No OTP is logged or shown in the app.
