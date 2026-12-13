import '../../core/services/database_service.dart';
import '../../core/services/device_info_service.dart';
import '../../core/services/storage_service.dart';
import '../models/feedback_entry.dart';

/// Clean repository abstraction coordinating device metadata, Scoped Storage
/// media persistence, SHA-256 tamper hashing, and SQLite transactions.
abstract interface class FeedbackRepository {
  /// Captures hardware metadata, copies attached media into
  /// `Downloads/FeedbackCollector`, computes the SHA-256 integrity hash, and
  /// inserts the entry into `feedback.db` inside a transaction.
  Future<FeedbackEntry> submitFeedback({
    required String deviceOwnerName,
    required String deviceOwnerEmail,
    required String userName,
    required String userEmail,
    required String userContact,
    required String bugTitle,
    required String bugDescription,
    List<String> mediaPaths = const [],
  });

  /// Fetches all stored feedback entries ordered newest first.
  Future<List<FeedbackEntry>> fetchAllFeedback();

  /// Returns total persisted feedback count.
  Future<int> getFeedbackCount();

  /// Exports all persisted feedback entries into `Downloads/FeedbackCollector`
  /// as an RFC-4180 CSV file.
  Future<ExportResult> exportCsvToDownloads();
}

/// Production implementation backed by [DeviceInfoService], [StorageService],
/// and [DatabaseService].
class FeedbackRepositoryImpl implements FeedbackRepository {
  FeedbackRepositoryImpl({
    required DeviceInfoService deviceInfoService,
    required StorageService storageService,
    required DatabaseService databaseService,
  })  : _deviceInfoService = deviceInfoService,
        _storageService = storageService,
        _databaseService = databaseService;

  final DeviceInfoService _deviceInfoService;
  final StorageService _storageService;
  final DatabaseService _databaseService;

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
    final createdAt = DateTime.now().toUtc();
    final entryUuid = FeedbackEntry.generateUuid(
      '$deviceOwnerEmail|$userEmail|$bugTitle',
    );
    final userDevice = await _deviceInfoService.getDeviceInfo();

    final persistedMediaPaths = await _storageService.copyMediaToDownloads(
      entryUuid: entryUuid,
      sourcePaths: mediaPaths,
    );

    const syncStatus = 'PENDING';
    final integrityHash = FeedbackEntry.computeIntegrityHash(
      entryUuid: entryUuid,
      deviceOwnerName: deviceOwnerName,
      deviceOwnerEmail: deviceOwnerEmail,
      userName: userName,
      userEmail: userEmail,
      userContact: userContact,
      bugTitle: bugTitle,
      bugDescription: bugDescription,
      userDevice: userDevice,
      mediaPaths: persistedMediaPaths,
      syncStatus: syncStatus,
      createdAt: createdAt,
    );

    final entry = FeedbackEntry(
      entryUuid: entryUuid,
      deviceOwnerName: deviceOwnerName,
      deviceOwnerEmail: deviceOwnerEmail,
      userName: userName,
      userEmail: userEmail,
      userContact: userContact,
      bugTitle: bugTitle,
      bugDescription: bugDescription,
      userDevice: userDevice,
      mediaPaths: persistedMediaPaths,
      integrityHash: integrityHash,
      syncStatus: syncStatus,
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
  Future<ExportResult> exportCsvToDownloads() async {
    final entries = await _databaseService.getAllFeedback();
    return _storageService.exportCsvToDownloads(entries);
  }
}
