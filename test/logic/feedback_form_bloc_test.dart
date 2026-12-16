import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_app/core/errors/failures.dart';
import 'package:remoteward_app/core/services/media_service.dart';
import 'package:remoteward_app/core/services/storage_service.dart';
import 'package:remoteward_app/data/models/feedback_entry.dart';
import 'package:remoteward_app/data/repositories/feedback_repository.dart';
import 'package:remoteward_app/logic/feedback_form_bloc/feedback_form_bloc.dart';

class _FakeFeedbackRepository implements FeedbackRepository {
  bool shouldFail = false;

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
    if (shouldFail) {
      throw const DbFailure(message: 'Simulated SQLite insert failure');
    }
    final now = DateTime.utc(2026, 12, 13);
    const uuid = '11111111-2222-3333-4444-555555555555';
    const userDevice = 'Google Pixel 9 (Android 15, SDK 35)';
    return FeedbackEntry(
      id: 1,
      entryUuid: uuid,
      deviceOwnerName: deviceOwnerName,
      deviceOwnerEmail: deviceOwnerEmail,
      userName: userName,
      userEmail: userEmail,
      userContact: userContact,
      bugTitle: bugTitle,
      bugDescription: bugDescription,
      userDevice: userDevice,
      mediaPaths: mediaPaths,
      integrityHash: FeedbackEntry.computeIntegrityHash(
        entryUuid: uuid,
        deviceOwnerName: deviceOwnerName,
        deviceOwnerEmail: deviceOwnerEmail,
        userName: userName,
        userEmail: userEmail,
        userContact: userContact,
        bugTitle: bugTitle,
        bugDescription: bugDescription,
        userDevice: userDevice,
        mediaPaths: mediaPaths,
        syncStatus: 'PENDING',
        createdAt: now,
      ),
      createdAt: now,
    );
  }

  @override
  Future<List<FeedbackEntry>> fetchAllFeedback() async => const [];

  @override
  Future<int> getFeedbackCount() async => 0;

  @override
  Future<ExportResult> exportCsvToDownloads() async {
    return const ExportResult(
      fileName: 'feedback_export_20261213_120000.csv',
      locationUri: 'content://downloads/feedback_export_20261213_120000.csv',
      recordCount: 1,
    );
  }
}

class _FakeMediaService extends MediaService {
  @override
  Future<List<String>> pickGalleryImages({int imageQuality = 85}) async {
    return ['/tmp/screenshot_1.png'];
  }

  @override
  Future<String?> captureFromCamera({int imageQuality = 85}) async {
    return '/tmp/camera_1.jpg';
  }

  @override
  Future<String?> pickVideoFromGallery() async {
    return '/tmp/repro_1.mp4';
  }
}

void main() {
  late _FakeFeedbackRepository repository;
  late _FakeMediaService mediaService;

  setUp(() {
    repository = _FakeFeedbackRepository();
    mediaService = _FakeMediaService();
  });

  group('FeedbackFormBloc', () {
    blocTest<FeedbackFormBloc, FeedbackFormState>(
      'updates details, bug description, attaches media, and submits cleanly',
      build: () => FeedbackFormBloc(
        feedbackRepository: repository,
        mediaService: mediaService,
      ),
      act: (bloc) => bloc
        ..add(
          const FeedbackUserDetailsUpdated(
            userName: 'Alex Rivera',
            userEmail: 'alex@example.com',
            userContact: '+15550192834',
          ),
        )
        ..add(
          const FeedbackBugDescriptionUpdated(
            bugTitle: 'App crashes on export',
            bugDescription: 'Tapping export button causes an immediate crash.',
          ),
        )
        ..add(const FeedbackGalleryImagesRequested())
        ..add(
          const FeedbackSubmitted(
            deviceOwnerName: 'Monu',
            deviceOwnerEmail: 'owner@example.com',
          ),
        ),
      expect: () => [
        isA<FeedbackFormState>()
            .having((s) => s.userName, 'userName', 'Alex Rivera')
            .having((s) => s.userContact, 'userContact', '+15550192834'),
        isA<FeedbackFormState>()
            .having((s) => s.bugTitle, 'bugTitle', 'App crashes on export'),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.pickingMedia),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.editing)
            .having((s) => s.mediaPaths, 'mediaPaths', ['/tmp/screenshot_1.png']),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.submitting),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.submitted)
            .having((s) => s.submittedEntry?.id, 'submittedEntry.id', 1)
            .having((s) => s.submittedEntry?.syncStatus, 'syncStatus', 'PENDING'),
      ],
    );

    blocTest<FeedbackFormBloc, FeedbackFormState>(
      'emits DbFailure when repository submit throws',
      build: () {
        repository.shouldFail = true;
        return FeedbackFormBloc(
          feedbackRepository: repository,
          mediaService: mediaService,
        );
      },
      act: (bloc) => bloc.add(
        const FeedbackSubmitted(
          deviceOwnerName: 'Monu',
          deviceOwnerEmail: 'owner@example.com',
        ),
      ),
      expect: () => [
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.submitting),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.failure)
            .having((s) => s.failure, 'failure', isA<DbFailure>()),
      ],
    );
  });
}
