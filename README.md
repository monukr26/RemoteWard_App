# User Feedback Collection Application

A production-ready Flutter Android application for collecting structured user feedback, capturing screenshots/camera photos/videos, persisting records offline in SQLite with SHA-256 integrity hashes, and exporting CSV reports to `Downloads/FeedbackCollector` behind a biometric/device-PIN security gate.

For architectural rationale, security design, challenges, and future improvements, see [DESIGN.md](DESIGN.md).

---

## Features

- **Google Sign-In + Firebase Authentication**: Device-owner login gate via `firebase_auth` and `google_sign_in`.
- **5-Screen Animated Flow**:
  1. **Login Screen** (`LoginScreen`)
  2. **User Details Screen** (`UserDetailsScreen`) — reporter details, live saved entry badge, and owner CSV export button
  3. **Bug Description Screen** (`BugDescriptionScreen`) — issue summary and detailed reproduction notes
  4. **Media Collection Screen** (`MediaCollectionScreen`) — gallery images, camera capture, and video clips
  5. **Thank You Screen** (`ThankYouScreen`) — SHA-256 summary, CSV export, and automatic 4-second redirect back to `UserDetailsScreen`
- **Offline SQLite Persistence (`feedback.db`)**: Transactional storage with `created_at` and `sync_status` (`PENDING`) indexes.
- **Scoped Storage (`Downloads/FeedbackCollector`)**: Copies attached media and generates RFC-4180 CSV exports (`Device Owner`, `User Details`, `Bug/Issue`, `User Device`, `Description and Media Links`) via `media_store_plus`.
- **Biometric & Credential Gate**: Protects CSV export with `local_auth` (`biometricOnly: false` for fingerprint/face + PIN/password fallback).

---

## Project Structure

```text
lib/
├── core/
│   ├── di/service_locator.dart          # get_it registrations (setupLocator)
│   ├── errors/failures.dart             # Sealed Failure classes
│   ├── navigation/smooth_page_route.dart# Slide + fade page transitions
│   ├── observers/app_bloc_observer.dart # Global BlocObserver logging
│   ├── services/                        # Auth, Biometric, Database, DeviceInfo, Media, Storage
│   └── theme/app_theme.dart             # Material 3 theme & design tokens
├── data/
│   ├── models/feedback_entry.dart       # FeedbackEntry, SQLite & 5-column CSV mapping
│   └── repositories/feedback_repository.dart
├── logic/
│   ├── auth_bloc/                       # AuthBloc, events, states
│   ├── export_cubit/                    # ExportCubit, states
│   └── feedback_form_bloc/              # FeedbackFormBloc, events, states
├── presentation/
│   ├── screens/                         # 5-screen collection flow
│   └── widgets/                         # Step header, media tiles, form fields, banners
└── main.dart
```

---

## Setup & Running

### 1. Prerequisites
- Flutter SDK (`3.41+`, Dart `3.11+`)
- Android SDK (`compileSdk 36`, `targetSdk 36`)
- A Firebase project with **Google Sign-In** enabled

### 2. Firebase Configuration
1. Download `google-services.json` from the Firebase Console for package `com.test.remoteward.remoeward_app` and place it at:
   ```text
   android/app/google-services.json
   ```
2. Register your debug/release **SHA-1** fingerprint in Firebase Console → Project Settings → Your Android App.
3. Ensure the Web Client ID in `lib/core/services/auth_service.dart` (`_serverClientId`) matches the Web OAuth client ID in your `google-services.json`.

### 3. Install, Verify & Build
```bash
# Install Dart/Flutter packages
flutter pub get

# Static analysis
flutter analyze

# Run unit, BLoC, and widget tests
flutter test

# Build debug APK
flutter build apk --debug

# Run on a connected Android device/emulator
flutter run
```
