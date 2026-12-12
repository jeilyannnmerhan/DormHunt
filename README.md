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

## Supabase backend (real accounts, shared data, live chat)

The app can run against a Supabase project. Without keys it keeps the on-device demo mode described above, so `flutter test` and quick demos still work offline.

**One-time setup**

1. Create a project at supabase.com.
2. Open **SQL Editor**, paste `supabase/schema.sql`, and run it. It creates the tables, security policies (RLS), the signup trigger, realtime for chat, and 3 demo dorms.
3. For development, go to **Authentication > Providers > Email** and turn off **Confirm email** so new accounts can sign in immediately. Turn it back on for production.
4. Copy the **Project URL** and the **anon / publishable key** from **Project Settings > API**. Never put the `service_role` key in the app.

**Run with your keys**

```powershell
flutter pub get
flutter run -d chrome `
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
```

**What goes through Supabase when keys are set:** sign up / sign in / sign out, password-reset email, profiles, dorm listings and rooms (owners create/edit/delete, all students see them), saved dorms, room status/occupancy, student-to-owner chat (live), and the owner inquiries list. Settings (dark mode, toggles) stay on the device.

**Reservations:** students tap **Reserve** on a room in a dorm's details, optionally add a move-in date and a note, and track requests under **Reservations** in the menu. Owners see requests under **Reservations** and can approve, decline, or cancel. The database enforces the rules: only the dorm's owner can approve or decline, students can only cancel their own, a student can't have two open requests for the same room, and approving takes one slot from the room (cancelling an approved one gives it back). Demo dorms with no owner account can't take reservations. If you already ran `schema.sql` before, run it again; it's safe to re-run and adds the new columns, triggers and policies.

**Not done yet:** photo uploads (listings use the 3 bundled images) and push notifications.

**Keys file:** copy `env.example.json` to `env.json`, fill it in, and run with `flutter run --dart-define-from-file=env.json`. `env.json` is git-ignored.

## Troubleshooting Supabase

- **Login screen says "Demo mode"**: the app didn't get your keys. Run with `flutter run -d chrome --dart-define-from-file=env.json` (a plain `flutter run` ignores `env.json`). The red line under it says exactly what's missing.
- **"Your account has no profile yet" / old accounts can't sign in**: run the latest `supabase/schema.sql` again in the SQL Editor. It now creates profiles for accounts that signed up before the script was run.
- **"Confirm your email first"**: open the link from Supabase, or turn off **Confirm email** under Authentication > Providers > Email while developing.
- **"The database tables are missing" / "out of date"**: re-run `supabase/schema.sql` (safe to re-run).
- **Password reset on web**: start the app with `run_web.bat` (always `http://localhost:5000`) and add `http://localhost:5000/**` under Authentication > URL Configuration > Redirect URLs. Flow: *Forgot password?* → enter email → *Check your email* → the link opens the app on *Set a new password* → *Go to sign in*. Without the redirect URL, Supabase sends people to the project's Site URL instead.
- **Messaging / Reserve doesn't work on the 3 demo dorms**: re-run `supabase/schema.sql`. The demo dorms are given to the first Dorm Owner account (or to the first owner who signs up later), and that owner receives the chats and reservation requests. To pick a different owner, see the *DEMO DORM OWNER* section in `schema.sql`.

## Known infrastructure limits (local demo mode)

This MVP does not claim real cloud authentication, database sync, real-time chat, push notifications, or cloud image storage. Those features require a real provider project and credentials. SharedPreferences is local storage and is not a multi-device backend.

See `IMPLEMENTATION_PLAN.md` for the implementation phases and backend follow-up requirements.
