import 'package:bloc_test/bloc_test.dart';
import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_app/core/errors/failures.dart';
import 'package:remoteward_app/core/services/auth_service.dart';
import 'package:remoteward_app/core/services/biometric_service.dart';
import 'package:remoteward_app/core/services/media_service.dart';
import 'package:remoteward_app/core/services/storage_service.dart';
import 'package:remoteward_app/data/models/feedback_entry.dart';
import 'package:remoteward_app/data/repositories/feedback_repository.dart';
import 'package:remoteward_app/logic/auth_bloc/auth_bloc.dart';
import 'package:remoteward_app/logic/export_cubit/export_cubit.dart';
import 'package:remoteward_app/logic/feedback_form_bloc/feedback_form_bloc.dart';

class _FakeAuthService extends AuthService {
  AuthenticatedUser? stubCurrentUser;
  AuthenticatedUser? stubSignInUser;
  AuthFailure? signInError;
  bool signedOut = false;

  @override
  AuthenticatedUser? get currentUser => stubCurrentUser;

  @override
  Future<AuthenticatedUser> signInWithGoogle() async {
    if (signInError != null) {
      throw signInError!;
    }
    return stubSignInUser!;
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
    stubCurrentUser = null;
  }
}

class _FakeBiometricService extends BiometricService {
  bool shouldSucceed = true;
  BiometricFailure? failureToThrow;

  @override
  Future<bool> authenticateOwner({
    String reason = 'Verify your identity to export feedback records.',
  }) async {
    if (!shouldSucceed) {
      throw failureToThrow ??
          const BiometricFailure(
            message: 'Owner verification was cancelled.',
            code: 'userCanceled',
          );
    }
    return true;
  }
}

class _FakeFeedbackRepository implements FeedbackRepository {
  bool submitCalled = false;
  bool exportCalled = false;
  FeedbackEntry? lastSubmitted;
  StorageFailure? exportError;

  @override
  Future<FeedbackEntry> submitFeedback({
    required String deviceOwnerName,
    required String deviceOwnerEmail,
    required String userName,
    required String userEmail,
    required String userContact,
    required String bugTitle,
    required String bugDescription,
    List<String> mediaPaths = const [],
  }) async {
    submitCalled = true;
    final createdAt = DateTime.utc(2026, 12, 14, 10, 0, 0);
    const uuid = 'uuid-test-1234';
    const device = 'Google Pixel 9 (Android 15, SDK 35)';
    final hash = FeedbackEntry.computeIntegrityHash(
      entryUuid: uuid,
      deviceOwnerName: deviceOwnerName,
      deviceOwnerEmail: deviceOwnerEmail,
      userName: userName,
      userEmail: userEmail,
      userContact: userContact,
      bugTitle: bugTitle,
      bugDescription: bugDescription,
      userDevice: device,
      mediaPaths: mediaPaths,
      syncStatus: 'PENDING',
      createdAt: createdAt,
    );

    final entry = FeedbackEntry(
      id: 42,
      entryUuid: uuid,
      deviceOwnerName: deviceOwnerName,
      deviceOwnerEmail: deviceOwnerEmail,
      userName: userName,
      userEmail: userEmail,
      userContact: userContact,
      bugTitle: bugTitle,
      bugDescription: bugDescription,
      userDevice: device,
      mediaPaths: mediaPaths,
      integrityHash: hash,
      createdAt: createdAt,
    );
    lastSubmitted = entry;
    return entry;
  }

  @override
  Future<List<FeedbackEntry>> fetchAllFeedback() async =>
      lastSubmitted != null ? [lastSubmitted!] : const [];

  @override
  Future<int> getFeedbackCount() async => lastSubmitted != null ? 1 : 0;

  @override
  Future<ExportResult> exportCsvToDownloads() async {
    exportCalled = true;
    if (exportError != null) {
      throw exportError!;
    }
    return const ExportResult(
      fileName: 'feedback_export_20261214_100000.csv',
      locationUri:
          'content://media/external/downloads/feedback_export_20261214_100000.csv',
      recordCount: 1,
    );
  }
}

class _FakeMediaService extends MediaService {
  @override
  Future<List<String>> pickGalleryImages({int imageQuality = 85}) async {
    return ['/tmp/screen_1.png'];
  }

  @override
  Future<String?> captureFromCamera({int imageQuality = 85}) async {
    return '/tmp/photo_1.jpg';
  }

  @override
  Future<String?> pickVideoFromGallery() async {
    return '/tmp/repro_1.mp4';
  }
}

void main() {
  group('FeedbackEntry model & CSV formatting', () {
    final createdAt = DateTime.utc(2026, 12, 14, 9, 30, 0);

    String buildHash({String title = 'Crash, "Save" button'}) {
      return FeedbackEntry.computeIntegrityHash(
        entryUuid: 'uuid-001',
        deviceOwnerName: 'Monu Kumar',
        deviceOwnerEmail: 'owner@example.com',
        userName: 'Alex Rivera',
        userEmail: 'alex@example.com',
        userContact: '+1-555-0100',
        bugTitle: title,
        bugDescription: 'Line 1, comma\nLine 2 "quoted"',
        userDevice: 'Samsung Galaxy S24 (Android 15, SDK 35)',
        mediaPaths: const ['content://downloads/img1.png'],
        syncStatus: 'PENDING',
        createdAt: createdAt,
      );
    }

    test('computes deterministic SHA-256 integrityHash', () {
      final hashA = buildHash();
      final hashB = buildHash();
      final hashModified = buildHash(title: 'Different Title');

      expect(hashA, hasLength(64));
      expect(hashA, equals(hashB));
      expect(hashA, isNot(equals(hashModified)));
    });

    test('toCsvRow outputs exact 5 columns and escapes commas/quotes/newlines',
        () {
      expect(
        FeedbackEntry.csvHeaders,
        equals([
          'Device Owner',
          'User Details',
          'Bug/Issue',
          'User Device',
          'Description and Media Links',
        ]),
      );

      final entry = FeedbackEntry(
        id: 1,
        entryUuid: 'uuid-001',
        deviceOwnerName: 'Monu Kumar',
        deviceOwnerEmail: 'owner@example.com',
        userName: 'Alex Rivera',
        userEmail: 'alex@example.com',
        userContact: '+1-555-0100',
        bugTitle: 'Crash, "Save" button',
        bugDescription: 'Line 1, comma\nLine 2 "quoted"',
        userDevice: 'Samsung Galaxy S24 (Android 15, SDK 35)',
        mediaPaths: const ['content://downloads/img1.png'],
        integrityHash: buildHash(),
        createdAt: createdAt,
      );

      final row = entry.toCsvRow();
      expect(row, hasLength(5));
      expect(row[0], 'Monu Kumar (owner@example.com)');
      expect(row[1], 'Alex Rivera | alex@example.com | +1-555-0100');
      expect(row[2], 'Crash, "Save" button');
      expect(row[3], 'Samsung Galaxy S24 (Android 15, SDK 35)');
      expect(
        row[4],
        'Line 1, comma\nLine 2 "quoted" | Media: content://downloads/img1.png',
      );

      final encoded =
          const CsvEncoder().convert([FeedbackEntry.csvHeaders, row]);
      final decoded = const CsvDecoder().convert(encoded);
      expect(decoded, hasLength(2));
      expect(decoded[0], equals(FeedbackEntry.csvHeaders));
      expect(decoded[1], equals(row));
    });
  });

  group('AuthBloc', () {
    late _FakeAuthService authService;
    const owner = AuthenticatedUser(
      uid: 'uid-owner-1',
      email: 'owner@example.com',
      displayName: 'Monu Kumar',
    );

    setUp(() {
      authService = _FakeAuthService();
    });

    blocTest<AuthBloc, AuthState>(
      'emits AuthUnauthenticated on AuthCheckRequested when no user signed in',
      build: () => AuthBloc(authService: authService),
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => const [AuthUnauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthAuthenticated on AuthCheckRequested when session exists',
      build: () {
        authService.stubCurrentUser = owner;
        return AuthBloc(authService: authService);
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => const [AuthAuthenticated(owner)],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthAuthenticated] when Google Sign-In succeeds',
      build: () {
        authService.stubSignInUser = owner;
        return AuthBloc(authService: authService);
      },
      act: (bloc) => bloc.add(const AuthGoogleSignInRequested()),
      expect: () => const [AuthLoading(), AuthAuthenticated(owner)],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthError] when Google Sign-In fails',
      build: () {
        authService.signInError = const AuthFailure(
          message: 'Sign-In cancelled by user.',
          code: 'canceled',
        );
        return AuthBloc(authService: authService);
      },
      act: (bloc) => bloc.add(const AuthGoogleSignInRequested()),
      expect: () => [
        const AuthLoading(),
        isA<AuthError>().having(
          (s) => s.failure.code,
          'failure.code',
          'canceled',
        ),
      ],
    );
  });

  group('FeedbackFormBloc', () {
    late _FakeFeedbackRepository repository;
    late _FakeMediaService mediaService;

    setUp(() {
      repository = _FakeFeedbackRepository();
      mediaService = _FakeMediaService();
    });

    blocTest<FeedbackFormBloc, FeedbackFormState>(
      'collects multi-step input, attaches image & video, submits, and resets',
      build: () => FeedbackFormBloc(
        feedbackRepository: repository,
        mediaService: mediaService,
      ),
      act: (bloc) => bloc
        ..add(
          const FeedbackUserDetailsUpdated(
            userName: 'Jane Doe',
            userEmail: 'jane@example.com',
            userContact: '+91-9876543210',
          ),
        )
        ..add(
          const FeedbackBugDescriptionUpdated(
            bugTitle: 'Video upload stalls',
            bugDescription: 'Progress indicator stops at 90% on slow Wi-Fi.',
          ),
        )
        ..add(const FeedbackGalleryImagesRequested())
        ..add(const FeedbackVideoPickRequested())
        ..add(
          const FeedbackSubmitted(
            deviceOwnerName: 'Monu Kumar',
            deviceOwnerEmail: 'owner@example.com',
          ),
        )
        ..add(const ResetFeedbackForm()),
      verify: (_) {
        expect(repository.submitCalled, isTrue);
        expect(repository.lastSubmitted?.userName, 'Jane Doe');
        expect(
          repository.lastSubmitted?.mediaPaths,
          ['/tmp/screen_1.png', '/tmp/repro_1.mp4'],
        );
      },
      expect: () => [
        isA<FeedbackFormState>()
            .having((s) => s.userName, 'userName', 'Jane Doe')
            .having((s) => s.userContact, 'userContact', '+91-9876543210'),
        isA<FeedbackFormState>()
            .having((s) => s.bugTitle, 'bugTitle', 'Video upload stalls'),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.pickingMedia),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.editing)
            .having((s) => s.mediaPaths, 'mediaPaths', ['/tmp/screen_1.png']),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.pickingMedia),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.editing)
            .having(
              (s) => s.mediaPaths,
              'mediaPaths',
              ['/tmp/screen_1.png', '/tmp/repro_1.mp4'],
            ),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.submitting),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.submitted)
            .having((s) => s.submittedEntry?.id, 'submittedEntry.id', 42),
        const FeedbackFormState(),
      ],
    );
  });

  group('ExportCubit', () {
    late _FakeBiometricService biometricService;
    late _FakeFeedbackRepository repository;

    setUp(() {
      biometricService = _FakeBiometricService();
      repository = _FakeFeedbackRepository();
    });

    blocTest<ExportCubit, ExportState>(
      'blocks CSV export and emits ExportFailure when biometric auth fails',
      build: () {
        biometricService.shouldSucceed = false;
        return ExportCubit(
          biometricService: biometricService,
          feedbackRepository: repository,
        );
      },
      act: (cubit) => cubit.exportWithBiometricGate(),
      verify: (_) {
        expect(repository.exportCalled, isFalse);
      },
      expect: () => [
        const ExportLoading(message: 'Verifying biometrics...'),
        isA<ExportFailure>().having(
          (s) => s.failure,
          'failure',
          isA<BiometricFailure>(),
        ),
      ],
    );

    blocTest<ExportCubit, ExportState>(
      'exports CSV and emits ExportSuccess when biometric auth succeeds',
      build: () => ExportCubit(
        biometricService: biometricService,
        feedbackRepository: repository,
      ),
      act: (cubit) => cubit.exportWithBiometricGate(),
      verify: (_) {
        expect(repository.exportCalled, isTrue);
      },
      expect: () => [
        const ExportLoading(message: 'Verifying biometrics...'),
        const ExportLoading(message: 'Exporting CSV...'),
        isA<ExportSuccess>()
            .having((s) => s.result.recordCount, 'recordCount', 1)
            .having(
              (s) => s.result.fileName,
              'fileName',
              'feedback_export_20261214_100000.csv',
            ),
      ],
    );
  });
}
