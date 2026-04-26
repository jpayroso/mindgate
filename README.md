# MindGate

A gamified screen-time control app. MindGate gates distracting apps (Instagram,
TikTok, YouTube, etc.) behind 5–10 second brain-teaser challenges, tracks your
daily streak, and rewards you for building the habit.

> **Stack**: Flutter · Riverpod · Firebase (Anonymous Auth + Firestore) ·
> Hive (offline cache) · Android AccessibilityService + Overlay + Foreground
> Service for real on-device blocking.

---

## Quick start

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

The app boots in an **offline/simulated** mode even if Firebase isn't
configured yet — you can play with the UI and challenges immediately.

---

## 1. Firebase setup (required for sync & Google Sign-In)

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=<your-firebase-project-id>
```

This regenerates `lib/firebase_options.dart` and drops:

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

In the [Firebase Console](https://console.firebase.google.com/):

1. **Authentication → Sign-in method**: enable **Anonymous** and **Google**.
2. **Firestore Database → Create database** in native mode.
3. Paste the rules from `firebase/firestore.rules` (see below).

### Firestore rules (starter)

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
      match /unlocks/{doc} {
        allow read, write: if request.auth != null && request.auth.uid == uid;
      }
    }
  }
}
```

---

## 2. Android permissions (the hard part)

MindGate performs **real** blocking on Android via three cooperating native
components:

| Component | Responsibility |
| --------- | -------------- |
| `MindGateAccessibilityService` | Observes `TYPE_WINDOW_STATE_CHANGED` events to know which app just came to the foreground. |
| `AppBlockerForegroundService` | Persistent notification; owns the blocked-package set and per-package grace windows. |
| `ChallengeOverlayActivity`    | Transparent `TYPE_APPLICATION_OVERLAY` activity that pops the user out of the blocked app into MindGate's challenge screen. |

Required runtime permissions (declared in `AndroidManifest.xml`,
requested via the in-app `PermissionsPage`):

- **Accessibility Service** – user must enable MindGate in
  *Settings → Accessibility → Installed services*.
- **Display over other apps** (`SYSTEM_ALERT_WINDOW`) – user grants via
  *Settings → Apps → MindGate → Display over other apps*.
- **Usage access** (`PACKAGE_USAGE_STATS`) – user grants via
  *Settings → Apps → Special access → Usage access*.
- **Notifications** (`POST_NOTIFICATIONS`) – needed for the foreground
  service notification on Android 13+.

The on-boarding flow walks users through each of these with a clear
rationale screen, and the `BlockerChannel` polls their status so the UI
stays accurate.

---

## 3. iOS

iOS ships with the **simulated** blocker path — the UI, challenges, stats,
and gamification all work, but no real app blocking occurs. Apple's Screen
Time APIs (FamilyControls, DeviceActivity, ManagedSettings) require a
paid Family Controls entitlement from Apple and are out of scope for this
MVP.

---

## 4. Architecture

Clean architecture with Riverpod as the glue.

```
lib/
  core/          # theme, router, DI, platform channels, utilities
  domain/        # entities, repository interfaces, use cases, teaser engine
  data/          # models (freezed), Hive + Firestore + platform data sources, repo impls
  presentation/  # screens + Riverpod notifiers, shared widgets
```

Rules of the road:

- `domain/` is pure Dart — no Flutter, Firebase, or Hive imports.
- `data/` depends on `domain/`, implements repositories, owns codegen files.
- `presentation/` depends on `domain/` (use cases) and only indirectly on
  `data/` via Riverpod providers defined in `core/di/providers.dart`.

---

## 5. Code generation

Models use **freezed**, local adapters use **hive_ce_generator**, and
providers use **riverpod_generator**. Rerun after editing any annotated
file:

```bash
dart run build_runner build --delete-conflicting-outputs
# or, while iterating:
dart run build_runner watch --delete-conflicting-outputs
```

---

## 6. MVP feature map

| Screen | Path | Purpose |
| --- | --- | --- |
| Splash | `/` | Anonymous sign-in, route by onboarding/permission state. |
| Onboarding | `/onboarding` | 3-page intro, sets `onboardingDone`. |
| Permissions | `/permissions` | Checklist that opens each Android settings page and polls grant status. |
| Home | `/home` | Streak hero, level/XP, quick stats, primary CTA (practice). |
| App selection | `/select-apps` | Searchable list of installed apps, toggle blocks. |
| Challenge | `/challenge?pkg=` | Teaser host: countdown ring, choices, feedback. |
| Stats | `/stats` | Streak calendar, time-saved ring, teaser breakdown, badges. |
| Settings | `/settings` | Difficulty picker, Google upgrade, token refill, system toggles. |

## 7. Native blocker flow (Android)

1. User toggles an app ON in `/select-apps`. `BlockerRepositoryImpl`
   persists to Hive and pushes the new set to the native side via the
   `com.mindgate/blocker` MethodChannel.
2. `AppBlockerForegroundService` stores the set and shows a low-priority
   ongoing notification.
3. When the user opens a blocked app, `MindGateAccessibilityService`
   observes a `TYPE_WINDOW_STATE_CHANGED` and dispatches a
   `BLOCKED_FOREGROUND` intent to the foreground service.
4. The service pops `ChallengeOverlayActivity` (transparent, instantly
   finishes) to pull focus away and then launches `MainActivity` with
   `blocked_pkg` as an intent extra.
5. `MainActivity` re-emits the deep link on the `com.mindgate/deep_link`
   MethodChannel; `DeepLinkChannel` surfaces it as a Riverpod stream and
   `MindGateApp` calls `router.go('/challenge?pkg=…')`.
6. On success, the user grants `allowTemporary(pkg, 60s)` which adds a
   grace window so the next 60 seconds inside the blocked app aren't
   gated again.

