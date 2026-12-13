import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remoeward_app/core/errors/failures.dart';
import 'package:remoeward_app/core/services/media_service.dart';
import 'package:remoeward_app/core/services/storage_service.dart';
import 'package:remoeward_app/data/models/feedback_entry.dart';
import 'package:remoeward_app/data/repositories/feedback_repository.dart';
import 'package:remoeward_app/logic/feedback_form_bloc/feedback_form_bloc.dart';

class _FakeFeedbackRepository implements FeedbackRepository {
  bool shouldFail = false;

  @override
  Future<FeedbackEntry> submitFeedback({
    required String userId,
    required String reporterName,
    required String reporterEmail,
    required FeedbackCategory category,
    required FeedbackSeverity severity,
    required String title,
    required String description,
    String? stepsToReproduce,
    List<String> mediaPaths = const [],
  }) async {
    if (shouldFail) {
      throw const DbFailure(message: 'Simulated SQLite insert failure');
    }
    final now = DateTime.utc(2026, 12, 13);
    return FeedbackEntry(
      id: 1,
      userId: userId,
      reporterName: reporterName,
      reporterEmail: reporterEmail,
      category: category,
      severity: severity,
      title: title,
      description: description,
      stepsToReproduce: stepsToReproduce,
      mediaPaths: mediaPaths,
      deviceModel: 'Pixel 9',
      osVersion: 'Android 15 (API 35)',
      appVersion: '1.0.0+1',
      checksum: FeedbackEntry.generateChecksum(
        userId: userId,
        reporterEmail: reporterEmail,
        title: title,
        description: description,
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
  Future<ExportResult> exportFeedbackToDownloads() async {
    return const ExportResult(
      fileName: 'export.csv',
      locationUri: 'content://downloads/export.csv',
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
      'updates details, description, attaches gallery media, and submits cleanly',
      build: () => FeedbackFormBloc(
        feedbackRepository: repository,
        mediaService: mediaService,
      ),
      act: (bloc) => bloc
        ..add(
          const FeedbackUserDetailsUpdated(
            reporterName: 'Alex Rivera',
            reporterEmail: 'alex@example.com',
            category: FeedbackCategory.crash,
            severity: FeedbackSeverity.high,
          ),
        )
        ..add(
          const FeedbackBugDescriptionUpdated(
            title: 'App crashes on export',
            description: 'Tapping export button causes an immediate crash.',
          ),
        )
        ..add(const FeedbackGalleryImagesRequested())
        ..add(const FeedbackSubmitted(userId: 'uid-123')),
      expect: () => [
        isA<FeedbackFormState>()
            .having((s) => s.reporterName, 'reporterName', 'Alex Rivera')
            .having((s) => s.category, 'category', FeedbackCategory.crash),
        isA<FeedbackFormState>()
            .having((s) => s.title, 'title', 'App crashes on export'),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.pickingMedia),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.editing)
            .having((s) => s.mediaPaths, 'mediaPaths', ['/tmp/screenshot_1.png']),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.submitting),
        isA<FeedbackFormState>()
            .having((s) => s.status, 'status', FeedbackFormStatus.submitted)
            .having((s) => s.submittedEntry?.id, 'submittedEntry.id', 1),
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
      act: (bloc) => bloc.add(const FeedbackSubmitted(userId: 'uid-123')),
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
