# TripMate

A Flutter travel planning app using Firebase. This version contains Student 1 and Student 2 only.

## Run on Android

Install Flutter, Node 22, Firebase CLI and FlutterFire CLI. From the project directory:

```powershell
flutter pub get
flutterfire configure --project=studied-anchor-482215-t1 --platforms=android
flutter run
```

Enable Email/Password in Firebase Authentication and create the default Cloud Firestore database. Deploy the rules from this branch before registering accounts:

```powershell
firebase.cmd deploy --project studied-anchor-482215-t1 --only firestore:rules,firestore:indexes
```

## Shared structure

- `models/`: shared Dart models including `AppUser`.
- `services/`: Firebase access, account and notification logic.
- `providers/`: Provider state, including `AuthProvider.uid` to get the signed-in user's ID.
- `screens/`: authentication, home and profile. Add feature subdirectories for your own screens; add navigation destinations in `HomeScreen` when merging.
- `widgets/` and `theme/`: shared UI.
- `functions/`: authenticated profile check and automatic welcome notification.

Firestore account profiles: `users/{uid}` (uid, name, email, photoUrl, createdAt; optional phone, country, photoData, sharePhone, shareCountry). Favorites: `users/{uid}/favorites/{placeId}`. Devices: `users/{uid}/devices/{token}`, accessible only by that user. Do not put private email addresses or device tokens in group documents. Profiles are owner-only. Group features must implement scoped sharing before accessing any personal data. Privacy preferences are reserved for future integration. On Spark, small avatar thumbnails are stored as base64 in the private profile; when Storage is available, the existing Storage upload is used. Settings stores appearance and language locally; notifications are per device.

Student 1 merges to develop first; other students merge develop into their feature branches before extending the app. Do not share service-account credentials.

## Test

```powershell
flutter analyze
flutter test
npm.cmd --prefix functions install
firebase.cmd emulators:exec --project demo-tripmate --only firestore "npm.cmd --prefix functions test"
```

To use local Auth, Firestore, Storage and Functions (Java 21 required), start emulators in one terminal:

```powershell
firebase.cmd emulators:start --project demo-tripmate --only auth,firestore,storage,functions
```

On a USB-connected Android device, in a second terminal (use Android SDK adb if not on PATH):

```powershell
adb reverse tcp:9099 tcp:9099
adb reverse tcp:8080 tcp:8080
adb reverse tcp:9199 tcp:9199
adb reverse tcp:5001 tcp:5001
flutter run --dart-define=USE_FIREBASE_EMULATORS=true
```

Local mode uses a separate demo project ID and never sends a real FCM notification. Do not use local mode for the final cloud demonstration. Enable cloud storage and callable functions only if your team provisions both services and deploys their respective rules/functions on an approved Blaze project. Re-run FlutterFire configuration after provisioning the bucket. `flutter run --dart-define=ENABLE_CLOUD_STORAGE=true --dart-define=ENABLE_CLOUD_FUNCTIONS=true` enables these live features. Real FCM delivery can be checked using a physical device with Google Play services and the Firebase console; the welcome trigger needs a deployed function. On Spark, core Auth and Firestore are available; avatar upload and server-side functions are tested locally instead.


## Student 2 — Weather & Places

Student 2 adds live destination discovery and weather:

- **Explore:** search a city and filter nearby attractions, museums, parks, restaurants and viewpoints.
- **Weather:** current conditions and a five-day forecast, with a simple trip-planning tip.
- **Destination details:** category, coordinates and a shortcut to the weather view.
- **Favorites:** save and remove places in `users/{uid}/favorites/{placeId}`. The existing Firestore rules scope access to the signed-in owner.

### External data sources

- Weather and city geocoding: [Open-Meteo](https://open-meteo.com/).
- City lookup and place data: [OpenStreetMap Nominatim](https://nominatim.org/) and [Overpass API](https://overpass-api.de/).

The APIs are used without a private key. Place coverage depends on OpenStreetMap community data and public Overpass availability. The app shows loading, empty and retry states; a timeout or offline connection is surfaced with a retry action.

### Run after pulling the feature branch

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

Cloud favorites require a signed-in account in the existing Firebase project; no Google Cloud IAM permission is needed for ordinary app users. Do not commit API secrets, service-account files or generated build folders.

This combined project also includes Student 3 trips, reservations, itinerary and budget tools, and Student 4 group chat and AI.

## Student 4 — Final group chat and AI assistant

Group chat shows sender name, avatar (or initial), and message time. A separate AI tab provides travel recommendations, itinerary and budget suggestions. Its most recent 60 messages are stored locally per account; the backend receives up to 12 recent messages. The group profile is updated when the user opens the group or sends a message.

### Run Android

From the extracted project root:
```powershell
flutter pub get
firebase.cmd deploy --only firestore:rules --project studied-anchor-482215-t1
flutter devices
flutter run -d emulator-5554
```

Deploy the rules before testing chat. This replaces the deployed Firestore rules, not existing documents.

### Enable TripMate AI (Firebase AI Logic / Spark)

This version calls Gemini Developer API through the Firebase AI Logic Flutter SDK with model gemini-3.5-flash-lite. It does not use a Cloud Function or manually embedded Gemini API key. Leave the Firebase project on Spark. Access depends on free quotas and model availability.

1. Open Firebase Console > TripMate > AI Services > AI Logic > Get started.
2. Choose Gemini Developer API, not Agent Platform / Vertex AI. Complete the no-cost setup.
3. Run the debug Android app: `flutter pub get`, then `flutter run -d emulator-5554`.
4. Open the AI tab and ask a question. Look in the Flutter logs for the DebugAppCheckProvider debug token (or run `adb logcat -s DebugAppCheckProvider` in a second terminal).
5. Firebase Console > Security > App Check > Apps > com.tripmate.tripmate > Manage debug tokens. Register the token privately. Keep baseline protection enforced for Firebase AI Logic.
6. Reopen the app and try the AI again. Never publish the debug token or a debug build; Android release builds use Play Integrity, which must be separately registered/configured before distributing a release APK.

No rule deployment or Functions deployment is necessary for this AI migration. Existing Student 1 optional cloud functions remain separate. Local Firebase Emulator mode does not invoke live AI. Chat history remains on the device per account, and up to 12 recent messages plus 80 public available listing summaries are sent to Gemini. Do not enter sensitive information. Quotas are enforced by Firebase/Gemini instead of the obsolete custom server counters.

Voice and video now use Jitsi Meet Flutter SDK 13.4.2 inside a native meeting activity, without opening an external browser for the meeting. Both buttons use the same per-trip room and voice starts with the camera off. Android API 26+ is required. Jitsi may require the first participant to authenticate as moderator; authentication itself may open a sign-in browser. This does not implement incoming-call ringing or guaranteed membership on the public Jitsi server. A production app should use its own authenticated Jitsi service with short-lived meeting tokens.

### Verify

- Join the same trip with two accounts. Send messages and check sender names, avatars and times. Confirm a nonmember cannot read the chat.
- Try voice and video with both accounts.
- Open AI tab, ask for available trips, ask a follow-up, switch tabs and reopen the app. Check history is separate per account and can be cleared.
- Run `flutter analyze` and `flutter test`.
- Install Functions dependencies, then run the Firestore rules tests with the local emulator:
  `firebase.cmd emulators:exec --project demo-tripmate --only firestore "node --test functions/rules.test.js"`



## Native calls update

From the fresh extracted project directory:
```powershell
flutter pub get
flutter run -d emulator-5554
```
The Jitsi native libraries are downloaded on the first build and can take time and disk space. No Firestore schema changes were made by this update. Test from two Android devices with group membership, grant microphone/camera permissions, join the same meeting and hang up.

### Diagnose AI

- Access denied: verify AI Logic setup and register this installation's App Check token.
- Quota reached: wait for the free quota to reset. No automatic billing upgrade.
- Model unavailable: verify the configured model in Firebase AI Logic supported models.
- Timeout: check internet connection, then retry.
