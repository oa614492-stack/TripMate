# TripMate

TripMate is a mobile application designed to help users discover destinations, plan trips, manage travel budgets, and communicate with other travelers.

## Features

- User authentication and profile management.
- Destination discovery and weather forecasts.
- Favorite places.
- Trip creation, search, and booking.
- Itinerary and expense management.
- Group messaging.
- In-app voice and video meetings.
- Gemini-powered travel assistant.
- Arabic and English language support.
- Light and dark themes.

## Technologies

- Flutter and Dart
- Firebase Authentication
- Cloud Firestore
- Firebase App Check
- Firebase AI Logic
- Provider
- SharedPreferences
- OpenStreetMap and Open-Meteo
- Jitsi Meet SDK

## Project Structure

- `lib/models/` - Data models
- `lib/providers/` - State management
- `lib/screens/` - Application screens
- `lib/services/` - Firebase and API services
- `lib/widgets/` - Reusable components
- `lib/theme/` - Application themes
- `test/` - Automated tests

## Getting Started

Requirements: Flutter SDK, Android Studio, and an Android device or emulator.

```bash
flutter pub get
flutter run
```

Firebase must be configured before using the application. Gemini requires Firebase AI Logic and a valid App Check configuration.

Voice and video meetings use Jitsi. Availability and moderator authentication depend on the meeting service.

## Testing

```bash
flutter analyze
flutter test
```

## Team Contributions

| Member | Responsibility |
| --- | --- |
| Student 1 | Firebase, authentication, profile and settings |
| Student 2 | Weather, destination discovery and favorites |
| Student 3 | Trip management, booking, itinerary and budget |
| Student 4 | Group chat, voice and video meetings, and AI assistant |

## Course

Mobile Programming (Flutter & Dart)

Faculty of Computer and Information

Alexandria National University
