# Student 2 — TripMate Weather & Places

This working copy is on the local branch `feature/weather-places` and tracks `origin/feature/weather-places`.

## Added features
- Explore places by city using OpenStreetMap Nominatim + Overpass.
- Filter places by museums, parks, restaurants and viewpoints.
- Current weather and a five-day forecast using Open-Meteo.
- Destination details with coordinates and a location-specific weather view.
- Save/remove favorites in `users/{uid}/favorites/{placeId}` in Cloud Firestore.
- Loading, empty, timeout/network error and retry states for external API screens.

## Before running
From the project root in PowerShell:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

The current user's Firebase account must have access to the team's Firebase project for Favorites to sync with Firestore.

## Push the work
After checking the app and tests:

```powershell
git status
git add README.md pubspec.yaml pubspec.lock lib test
git commit -m "feat: add weather and places discovery"
git push origin feature/weather-places
```

The remote `feature/weather-places` branch existed at the initial project commit in the supplied repository snapshot. This local branch includes the Student 1 `feature/core-auth` commit as its parent, so the push should be a fast-forward if the remote branch has not changed since the snapshot. If Git reports a rejected/non-fast-forward push, stop and share the exact message rather than force-pushing.

## Data attribution
- Weather: Open-Meteo — https://open-meteo.com/
- Geocoding and places: OpenStreetMap Nominatim — https://nominatim.org/
- Nearby place results: Overpass API — https://overpass-api.de/

The public Overpass service can occasionally be busy; retry later if it returns an error.
