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

Trip creation, trip sharing, budgets and itineraries are reserved for Students 3 and 4 and are not included. The Firestore rules and index definitions are unchanged from the original Student 1/2 version. If already deployed, no Firestore deployment is needed.
