import '../../core/services/database_service.dart';
import '../../core/services/device_metadata_service.dart';
import '../../core/services/storage_service.dart';
import '../models/feedback_entry.dart';

/// Clean repository abstraction over local SQLite storage and MediaStore exports.
abstract interface class FeedbackRepository {
  /// Enriches a feedback draft with device metadata + SHA-256 checksum and
  /// persists it to SQLite.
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
  });

  /// Fetches all persisted feedback entries ordered newest first.
  Future<List<FeedbackEntry>> fetchAllFeedback();

  /// Returns total persisted feedback count.
  Future<int> getFeedbackCount();

  /// Exports all persisted feedback entries as CSV into MediaStore Downloads.
  Future<ExportResult> exportFeedbackToDownloads();
}

/// Production implementation backed by [DatabaseService], [StorageService],
/// and [DeviceMetadataService].
class FeedbackRepositoryImpl implements FeedbackRepository {
  FeedbackRepositoryImpl({
    required DatabaseService databaseService,
    required StorageService storageService,
    required DeviceMetadataService deviceMetadataService,
  })  : _databaseService = databaseService,
        _storageService = storageService,
        _deviceMetadataService = deviceMetadataService;

  final DatabaseService _databaseService;
  final StorageService _storageService;
  final DeviceMetadataService _deviceMetadataService;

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
    final metadata = await _deviceMetadataService.capture();
    final createdAt = DateTime.now().toUtc();
    final checksum = FeedbackEntry.generateChecksum(
      userId: userId,
      reporterEmail: reporterEmail,
      title: title,
      description: description,
      createdAt: createdAt,
    );

    final entry = FeedbackEntry(
      userId: userId,
      reporterName: reporterName,
      reporterEmail: reporterEmail,
      category: category,
      severity: severity,
      title: title,
      description: description,
      stepsToReproduce: stepsToReproduce,
      mediaPaths: List<String>.unmodifiable(mediaPaths),
      deviceModel: metadata.deviceModel,
      osVersion: metadata.osVersion,
      appVersion: metadata.appVersion,
      checksum: checksum,
      createdAt: createdAt,
    );

    return _databaseService.insertFeedback(entry);
  }

  @override
  Future<List<FeedbackEntry>> fetchAllFeedback() {
    return _databaseService.getAllFeedback();
  }

  @override
  Future<int> getFeedbackCount() {
    return _databaseService.getFeedbackCount();
  }

  @override
  Future<ExportResult> exportFeedbackToDownloads() async {
    final entries = await _databaseService.getAllFeedback();
    return _storageService.exportFeedbackCsv(entries);
  }
}
