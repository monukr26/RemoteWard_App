# Design Document — User Feedback Collection Application

## 1. Architecture & Design Choices

### Layered Clean Architecture
The application is organized into four strict layers under `lib/`:
- **Core (`lib/core/`)**: Dependency injection (`get_it` in `service_locator.dart`), typed sealed failures (`failures.dart`), global state diagnostics (`AppBlocObserver`), Material 3 theme & custom `SmoothPageRoute` transitions, and low-level platform services.
- **Data (`lib/data/`)**: Immutable `FeedbackEntry` domain model (`Equatable`) and the `FeedbackRepository` interface + `FeedbackRepositoryImpl` orchestration layer.
- **Logic (`lib/logic/`)**: Unidirectional state management via `flutter_bloc`:
  - `AuthBloc`: Firebase Auth & Google Sign-In session management.
  - `FeedbackFormBloc`: Multi-step wizard state, media attachments, submission, and form reset.
  - `ExportCubit`: Biometric/credential-gated CSV export pipeline.
- **Presentation (`lib/presentation/`)**: Clean Mobbin-inspired 5-screen flow (`LoginScreen` → `UserDetailsScreen` → `BugDescriptionScreen` → `MediaCollectionScreen` → `ThankYouScreen` with automatic 4-second countdown redirect back to `UserDetailsScreen`).

### State Management & Dependency Injection
- **`flutter_bloc`**: All UI widgets react strictly to immutable `Equatable` states and dispatch typed events/cubit actions. `AppBlocObserver` logs every creation, event, transition, and error globally via `dart:developer`.
- **`get_it`**: `setupLocator()` registers platform services (`DatabaseService`, `StorageService`, `AuthService`, `BiometricService`, `DeviceInfoService`, `MediaService`) and `FeedbackRepository` as lazy singletons, and BLoCs/Cubits as factories so screen-scoped cubits (`ExportCubit`) have clean lifecycles and can be mocked in tests.
- **Isolated SQLite `DatabaseService`**: Manages `feedback.db` behind a dedicated persistence boundary using parameterized queries and SQLite transactions (`db.transaction(...)`).

---

## 2. Security & Scoped Storage

- **Device-Owner Session Isolation**: `AuthService` integrates Google Sign-In (`google_sign_in` v7 with `serverClientId`) and Firebase Authentication. Unauthenticated users cannot access feedback collection screens.
- **Biometric + Device Credential Export Gate**: `BiometricService.authenticateOwner()` wraps `local_auth` with `biometricOnly: false` and `persistAcrossBackgrounding: true` (backed by `FlutterFragmentActivity` in `MainActivity.kt` and `USE_BIOMETRIC` in `AndroidManifest.xml`). Exporting collected feedback requires either fingerprint/face verification or the device's screen lock PIN/pattern/password fallback.
- **SHA-256 Tamper-Detection Hashing**: Before persisting an entry, `FeedbackRepositoryImpl` computes a canonical SHA-256 `integrityHash` (via `crypto`) across the UUID, owner identity, user details, bug title/description, device string, media links, sync status, and UTC timestamp.
- **Android 10+ Scoped Storage (`MediaStore`)**: `StorageService` stages temporary files via `path_provider` and persists attached images, videos, and RFC-4180 CSV exports (`CsvEncoder` from `csv`) directly into `Downloads/FeedbackCollector` using `media_store_plus` without requiring `MANAGE_EXTERNAL_STORAGE` or broad legacy write permissions on Android 11+.

---

## 3. Scalability & Production Readiness

- **Offline-First Sync Schema**: Every `FeedbackEntry` carries a deterministic `entry_uuid` and `sync_status` (defaulting to `'PENDING'`), backed by SQLite indexes (`idx_feedback_created_at`, `idx_feedback_sync_status`) so a background uploader can batch-sync pending records to Firestore/REST APIs without schema redesign.
- **Typed Failure Hierarchy**: Platform and I/O exceptions are caught at service boundaries and mapped to a sealed `Failure` hierarchy (`AuthFailure`, `StorageFailure`, `BiometricFailure`, `DbFailure`) for predictable UI error banners.
- **Release Hardening**: Configured `compileSdk = 36`, `targetSdk = 36`, `isMinifyEnabled = true`, and Gson + `media_store_plus` keep rules in `android/app/proguard-rules.pro`.

---

## 4. Challenges Faced & Future Improvements

### Challenges Faced
1. **Android 10+ Scoped Storage & `media_store_plus` Consumption**: `MediaStore.saveFile` deletes the provided temporary file after moving its bytes into MediaStore. To avoid deleting original user gallery photos/videos, `StorageService.copyMediaToDownloads` stages isolated copies in `getTemporaryDirectory()` and cleans them up in a `finally` block.
2. **Gradle TLS, SDK 36 & Kotlin 2.4.0 Alignment**:
   - Configured TLSv1.2 JVM flags (`-Dhttps.protocols=TLSv1.2 -Djdk.tls.client.protocols=TLSv1.2`) and capped `org.gradle.workers.max=2` in `android/gradle.properties` to resolve Maven artifact download handshakes.
   - Upgraded `compileSdk` / `targetSdk` to `36` for modern AndroidX plugins and upgraded `org.jetbrains.kotlin.android` to `2.4.0` (migrating `kotlinOptions` to the `kotlin { compilerOptions { ... } }` DSL) to match `firebase-auth-25.0.0-api.jar` metadata.
3. **Major Package API Changes**: Adapted to `google_sign_in` `^7.2.0` (`GoogleSignIn.instance.initialize(serverClientId: ...)` + `authenticate()`), `local_auth` `^3.0.2` (`persistAcrossBackgrounding` + `LocalAuthException`), and `csv` `^8.1.0` (`CsvEncoder` replacing `ListToCsvConverter`).
4. **Responsive Multi-Action Media Layout**: Replaced narrow horizontal `OutlinedButton.icon` buttons on `MediaCollectionScreen` with vertical `_MediaSourceButton` tiles so labels never wrap mid-word on compact Android screens.

### Future Improvements
- **Background Cloud Sync**: Add a `WorkManager` / `Connectivity` sync worker that uploads `'PENDING'` entries and media to Firebase Storage + Firestore and flips `sync_status` to `'SYNCED'`.
- **SQLCipher Database Encryption**: Encrypt `feedback.db` at rest using `sqflite_sqlcipher` with a key stored in Android Keystore.
- **Client-Side Media Compression**: Compress large video recordings and resize high-resolution screenshots prior to copying into `Downloads/FeedbackCollector`.
- **Feedback History Inspector**: Add a searchable owner list screen to review, verify SHA-256 checksums, and delete individual stored entries.
