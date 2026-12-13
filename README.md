<p align="center">
  <img src="assets/images/dormhunt_logo.svg" alt="DormHunt Logo" width="340" />
</p>

<p align="center">
  <strong>Find affordable dormitories, boarding houses, and bed spaces near Batangas State University – Alangilan Campus.</strong>
</p>

<p align="center">
  <a href="https://dormhunt-nine.vercel.app"><strong>Live Web Demo</strong></a>
  &nbsp;•&nbsp;
  Built with <strong>Flutter</strong>, <strong>Dart</strong>, <strong>Supabase</strong> &amp; <strong>OpenStreetMap</strong>
</p>

---

## Overview

**DormHunt** is a cross-platform Flutter application (Android & Web) designed to connect BatStateU Alangilan students with nearby dormitory owners. Students can browse listings, filter by price and room type, view interactive map locations, reserve rooms, and chat with owners in real time. Dorm owners can manage properties with photo uploads, pin exact map coordinates, handle room slots, and review reservation requests.

## Key Features

### Student Experience
- **Explore & Smart Filters**: Search by dorm name or street, filter by price range and room type (`Single`, `Shared`, `Bedspace`), and bookmark favorites under **Saved Dormitories**.
- **Interactive Dorm Details**: View property photos, amenities/inclusions, host verification, per-room availability badges, and an embedded OpenStreetMap pin (`flutter_map`).
- **Room Reservations**: Send reservation requests with optional move-in date and notes, and track live status (`Pending`, `Approved`, `Declined`, `Cancelled`).
- **Real-Time Chat & Notifications**: Live student-to-owner messaging with quick-reply chips and instant in-app notifications for incoming messages and reservation updates.

### Dorm Owner Experience
- **Property Management**: Create, edit, and delete dorm listings with photo uploads (`image_picker` + Supabase Storage) and a tap-to-pin **Map Location Picker**.
- **Room & Slot Control**: Update room rates, capacities, and real-time slot availability.
- **Reservation Review & Inquiries**: Approve, decline, or cancel reservation requests and reply to student inquiries in real time.

### Platform & UX
- **Role-Based Auth**: Separate **Student** and **Dorm Owner** accounts with registration, login, and password reset via Supabase Auth (with offline local demo fallback).
- **Light & Dark Mode**: Live theme switching persisted in Settings.
- **Responsive Design**: Adapts cleanly across mobile phones, tablets, and desktop/web browsers.

---

## Tech Stack

- **Frontend**: Flutter (Material 3), Dart, `google_fonts` (`Lexend` & `Fredoka`)
- **Backend**: Supabase (`supabase_flutter`) — Auth, PostgreSQL + RLS, Realtime, Storage
- **Maps**: `flutter_map` + `latlong2` (OpenStreetMap tiles)
- **Media & Local State**: `image_picker`, `shared_preferences`

---

## Getting Started

### 1. Prerequisites
- Flutter SDK (`>=3.3.0 <4.0.0`)
- A Supabase project (optional — runs in local demo mode if no keys are supplied)

### 2. Supabase One-Time Setup
1. Create a project at [supabase.com](https://supabase.com).
2. In the **SQL Editor**, run [`supabase/schema.sql`](supabase/schema.sql) to create tables, RLS policies, triggers, and Realtime publications.
3. Run [`supabase/storage.sql`](supabase/storage.sql) once to create the `dorm-photos` Storage bucket and owner upload policies.
4. Copy `env.example.json` to `env.json` (git-ignored) and add your **Project URL** and **anon / publishable key**:
   ```json
   {
     "SUPABASE_URL": "https://YOUR-PROJECT.supabase.co",
     "SUPABASE_ANON_KEY": "YOUR-PUBLISHABLE-KEY"
   }
   ```

### 3. Run the App

```powershell
flutter pub get

# Run on Web with Supabase
flutter run -d chrome --dart-define-from-file=env.json

# Run on Android device/emulator
flutter run -d android --dart-define-from-file=env.json
```

*(You can also run `run_web.bat` on Windows.)*

### 4. Build for Release

```powershell
# Android APK
flutter build apk --release --dart-define-from-file=env.json

# Web bundle
flutter build web --release --dart-define-from-file=env.json
```

### 5. Run Checks & Tests

```powershell
flutter analyze
flutter test
```

---

## Project Structure

```text
lib/
├── main.dart                         # App entry point, Supabase init, theme wiring
├── theme.dart                        # AppColors, light/dark AppPalette, responsive scaling
├── models/
│   ├── dorm.dart                     # Dorm & Room models + Supabase serializers
│   └── reservation.dart              # Reservation model + status helpers
├── screens/
│   ├── login_screen.dart             # Role-based sign-in
│   ├── register_screen.dart          # Student / Owner account creation
│   ├── forgot_password_screen.dart   # Password reset flow
│   ├── student_shell_screen.dart     # Explore, Saved, Messages, Profile, Live Chat
│   ├── dorm_detail_screen.dart       # Dorm showcase, map, room reservation sheet
│   ├── owner_shell_screen.dart       # Dashboard, Properties, Add/Edit with photo & map pin
│   ├── reservations_screen.dart      # Student & Owner reservation management
│   └── settings_screen.dart          # Dark mode, notification toggles, account settings
├── services/
│   ├── supabase_config.dart          # Environment key loading & Supabase client
│   ├── cloud_repository.dart         # Supabase Auth, DB, Storage, Realtime queries
│   ├── app_repository.dart           # Unified cloud/local repository facade
│   └── realtime_notifications.dart   # Real-time in-app message & reservation alerts
└── widgets/
    └── dorm_image.dart               # Asset & network image renderer with fallback

supabase/
├── schema.sql                        # Tables, RLS policies, triggers, realtime
└── storage.sql                       # dorm-photos bucket & access policies
```

---

## Troubleshooting

- **App shows "Demo mode"**: Pass `--dart-define-from-file=env.json` when running or building (plain `flutter run` ignores `env.json`).
- **"Confirm your email first"**: Confirm via email link, or disable **Confirm email** under *Authentication → Providers → Email* during development.
- **Password reset redirect on web**: Add your app URL (e.g. `https://dormhunt-nine.vercel.app/**` or `http://localhost:5000/**`) under *Authentication → URL Configuration → Redirect URLs* in Supabase.
