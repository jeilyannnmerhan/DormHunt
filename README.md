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

## Demo behavior

- Student and Dorm Owner tabs provide separate local demo sessions.
- The app validates login form input and persists the selected role locally.
- Saved dorms, profile edits, settings, room status, and local chat messages persist on the device.
- Dorm, room, and inquiry content are local demo data from the existing app model.

## Known infrastructure limits

This MVP does not claim real cloud authentication, database sync, real-time chat, push notifications, or cloud image storage. Those features require a real provider project and credentials.

See `IMPLEMENTATION_PLAN.md` for the implementation phases and backend follow-up requirements.
