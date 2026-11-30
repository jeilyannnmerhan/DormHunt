# DormHunt

DormHunt is a Flutter application for helping students find dormitories near Batangas State University - Alangilan Campus.

## Run

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

Use `flutter run -d chrome` for the web build.

## Implemented MVP behavior

- Student and Dorm Owner tabs provide separate local demo sessions.
- Local account registration and login use SHA-256 password hashes stored on-device.
- Local password reset updates matching role/email accounts.
- Property create, edit, and delete operations persist on-device.
- Dorm detail maps use free OpenStreetMap tiles with flutter_map.
- Owner inquiries can be marked read locally.
- The app validates login form input and persists the selected role locally.
- Saved dorms, profile edits, settings, room status, and local chat messages persist on the device.
- Dorm, room, and inquiry content are local demo data from the existing app model.

## Known infrastructure limits

This MVP does not claim real cloud authentication, database sync, real-time chat, push notifications, or cloud image storage. Those features require a real provider project and credentials. SharedPreferences is local storage and is not a multi-device backend.

See `IMPLEMENTATION_PLAN.md` for the implementation phases and backend follow-up requirements.
