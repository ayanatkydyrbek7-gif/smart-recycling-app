# Smart Recycling App (Flutter MVP)

This is a production-ready MVP for the Smart Recycling App.

## Features
- Firebase Auth (email/password + Google)
- Firestore real-time CRUD
- Firebase Storage uploads
- Google Maps (recycling locations)
- Points + levels + premium toggle
- Push notifications (FCM)
- Multi-language (EN/RU/KK)
- Dark mode

## Run
```bash
flutter pub get
flutter run
```

## Firebase
1. Create Firebase project
2. Add Android + iOS apps
3. Download:
   - `google-services.json` -> `android/app/`
   - `GoogleService-Info.plist` -> `ios/Runner/`
4. Enable Auth providers, Firestore, Storage, FCM
5. Run FlutterFire:
```bash
flutterfire configure
```

## Data Model
- Users
- RecyclingLogs
- RecyclingLocations
