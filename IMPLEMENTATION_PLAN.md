# DormHunt Implementation Plan

## Goal

Complete the DormHunt MVP using the existing visual design, simple Flutter/Dart implementation, and local demo persistence. No fake cloud backend, invented credentials, or external service configuration will be added.

## Scope Rules

- Preserve existing screens, colors, typography, card shapes, and navigation.
- Use `shared_preferences` for local MVP persistence.
- Keep all content and asset changes tied to existing app data and the 3 available dorm images.
- Do not add payment, admin moderation, public APIs, or real-time chat services unless credentials/configuration are later provided.
- Cloud authentication and cloud database support are infrastructure follow-ups, not simulated in UI.

## Phase 1: App Foundation

### Tasks

- Define an in-app repository/service for reads and writes.
- Persist saved dorm names, room edits, settings, role, profile values, and local chats.
- Replace direct static writes where state changes are expected.
- Preserve the existing Dorm and Room models.
- Keep sample content but make it mutable in the running app.

### Acceptance

- Supported values survive app restart.
- Defaults remain usable with a clean app install.
- The app still opens directly in Login when no session exists.

## Phase 2: Login and Account Flows

### Tasks

- Convert login fields from placeholders to controlled text fields.
- Add email/password validation and password visibility control.
- Support demo validation for Student and Dorm Owner tabs.
- Add Forgot Password UI and a clear local-demo confirmation state.
- Add logout behavior from Profiles/menus.
- Persist the selected role/session locally for role routing.

### Acceptance

- Invalid input is blocked with inline feedback.
- Valid demo credentials reach the matching role shell.
- Forgot Password does not claim an email was sent unless a real provider exists.
- Logout returns to Login and clears the active session.

## Phase 3: Student Explore

### Tasks

- Restore search, price, and room filters.
- Add reset filters action.
- Preserve saved dorm selection.
- Add correct no-results state.
- Make dorm cards open details.
- Add location text and current filter state to the existing header.

### Acceptance

- Search works across name/address.
- Price and room filters compose with search.
- Reset returns to all dorms.
- Saved-only view reflects persisted saves.

## Phase 4: Student Saved and Profile

### Tasks

- Make heart buttons update save state.
- Make Saved Dormitories open saved-only Explore view.
- Add editable profile fields:
  - Name
  - Email
  - Mobile number
- Persist profile edits locally.
- Add profile/logout actions in existing menu/navigation.

### Acceptance

- Save/remove operations are immediate and persist after restart.
- Profile edits update profile display without redesigning the profile screen.

## Phase 5: Student Dorm Details and Chat

### Tasks

- Improve the existing detail screen using real model fields.
- Replace or clearly label the map placeholder only if no map SDK/key is available.
- Make Message Owner open a local chat thread.
- Add sent-message state and persisted local conversation history.
- Add a no-chat state and safe empty message validation.
- Ensure status labels and room availability use model state.

### Acceptance

- Dorm detail reflects selected dorm data.
- Room status, price, capacity, and owner data are consistent.
- Chat accepts and displays sent messages locally.
- Reload retains local chat history.

## Phase 6: Dorm Owner Dashboard

### Tasks

- Calculate owner metrics from room data.
- Make room cards open the existing room editor.
- Add room label/rate/occupied-bed edits.
- Persist room status and occupancy locally.
- Add no-properties state.
- Reflect edited room status in owner metrics.

### Acceptance

- Save updates room state and returns to dashboard consistently.
- Active and Fully Occupied controls have exclusive state.
- Occupancy cannot exceed room capacity.
- Changes survive app restart.

## Phase 7: Owner Properties and Inquiries

### Tasks

- Add property create/edit/delete controls using existing design patterns.
- Use existing dorm data/images rather than inventing new image assets.
- Add inquiry list state and empty state.
- Open a local conversation from an inquiry.
- Mark unread/opened state locally.
- Persist owner profile edits.

### Acceptance

- Property operations update the existing owner content.
- Inquiry open state updates reliably.
- Local chat and inquiry states remain separate but consistent.

## Phase 8: Settings and UX States

### Tasks

- Connect Settings toggles to persisted preferences.
- Implement notification preference behavior if no OS push service exists.
- Implement a local appearance preference without broad theming changes.
- Add location preference only as app behavior, not OS permission claims.
- Add loading, error, offline, and confirmation states where actions mutate data.
- Add confirmation dialogs for logout and destructive property deletes.

### Acceptance

- Settings values survive restart.
- No UI action claims real push notifications, cloud sync, or permissions it does not perform.

## Phase 9: Asset and Content Completion

### Tasks

- Use only the 3 existing dorm assets until original assets are supplied.
- Consolidate the 3 “Happy House Dorm” records into distinct, realistic records only if addresses/names are known.
- Otherwise preserve the verified existing screen content and avoid invented details.
- Add asset fallback widgets for missing images.
- Keep copy concise and consistent with the reference.

### Acceptance

- No broken asset paths.
- No unsupported or fabricated names/details.
- Every screenshot-driven label still matches the established design.

## Phase 10: Testing and Validation

### Tasks

- Replace/update the login smoke test.
- Add widget tests for:
  - Login role routing
  - Search/filter/reset
  - Saved dorm state
  - Empty saved/results/inquiry states
  - Room edit save behavior
  - Settings persistence
- Run Flutter analyzer and widget tests.
- Run Android/Windows where the environment supports it.
- Fix compile/runtime issues found during validation.

### Acceptance

- `flutter analyze` reports no issues.
- Focused widget tests pass.
- App launches and role routing works.
- No test relies on a live backend.

## Phase 11: Documentation and Delivery

### Tasks

- Update README with run, demo role, persistence, and limitation instructions.
- Document local-storage behavior and backend follow-up requirements.
- Record validation commands and known limitations.
- Create one implementation commit, or separate commits per task where practical.
- Push only after implementation and validation.

## Implemented Locally

- Local account registration and login for Student/Dorm Owner roles
- On-device SHA-256 password storage
- Local password reset
- Local profile, settings, saved dorm, room status, chat, reservation, inquiry-read, and property persistence
- Dorm Owner property create/edit/delete
- Custom properties displayed in Student Explore
- Free OpenStreetMap/flutter_map detail views with dorm coordinates

## Infrastructure Follow-up Not Implemented Locally

The following require a real project/provider and secrets:

- Supabase/Firebase authentication
- Multi-device cloud sync
- Real-time chat
- Push notifications
- Cloud image uploads
- Google Maps API integration
- Shared backend profile/inquiry/property records

These follow-ups should be added only after the provider, project URL, API keys, schema, and policies are supplied.
