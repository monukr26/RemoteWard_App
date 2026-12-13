import 'dart:io';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/models/feedback_entry.dart';
import '../errors/failures.dart';

/// Metadata describing a completed CSV export in `Downloads/FeedbackCollector`.
class ExportResult {
  const ExportResult({
    required this.fileName,
    required this.locationUri,
    required this.recordCount,
  });

  final String fileName;
  final String locationUri;
  final int recordCount;
}

/// Scoped Storage service using `media_store_plus` and `path_provider` to
/// persist media attachments and CSV exports into `Downloads/FeedbackCollector`.
class StorageService {
  StorageService({MediaStore? mediaStore})
      : _mediaStore = mediaStore ?? MediaStore();

  static const String appFolderName = 'FeedbackCollector';

  final MediaStore _mediaStore;
  bool _initialized = false;

  Future<void> _ensureMediaStoreReady() async {
    if (_initialized) return;
    MediaStore.appFolder = appFolderName;
    if (Platform.isAndroid) {
      await MediaStore.ensureInitialized();
    }
    _initialized = true;
  }

  /// Atomically copies attached screenshots, images, and videos into
  /// `Downloads/FeedbackCollector` via Android MediaStore Scoped Storage and
  /// returns the persisted MediaStore URIs (or fallback paths on non-Android).
  Future<List<String>> copyMediaToDownloads({
    required String entryUuid,
    required List<String> sourcePaths,
  }) async {
    if (sourcePaths.isEmpty) return const [];

    final persistedLinks = <String>[];
    final stagingDir = await getTemporaryDirectory();

    for (var i = 0; i < sourcePaths.length; i++) {
      final sourcePath = sourcePaths[i];
      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists()) {
        throw StorageFailure(
          message: 'Attached media file was not found: ${p.basename(sourcePath)}',
          code: 'missing_media_file',
        );
      }

      final ext = p.extension(sourcePath);
      final stagedName = 'feedback_${entryUuid}_${i + 1}$ext';
      final stagedFile = File(p.join(stagingDir.path, stagedName));

      try {
        // Stage a copy in temporary storage because MediaStore.saveFile
        // consumes and deletes the temporary source file on Android.
        await sourceFile.copy(stagedFile.path);

        if (Platform.isAndroid) {
          await _ensureMediaStoreReady();
          final saveInfo = await _mediaStore.saveFile(
            tempFilePath: stagedFile.path,
            dirType: DirType.download,
            dirName: DirName.download,
          );
          if (saveInfo == null) {
            throw StorageFailure(
              message: 'MediaStore failed to copy $stagedName to Downloads.',
              code: 'mediastore_media_copy_failed',
            );
          }
          persistedLinks.add(saveInfo.uri.toString());
        } else {
          final docsDir = await getApplicationDocumentsDirectory();
          final targetDir = Directory(p.join(docsDir.path, appFolderName));
          await targetDir.create(recursive: true);
          final targetFile = File(p.join(targetDir.path, stagedName));
          await stagedFile.copy(targetFile.path);
          persistedLinks.add(targetFile.path);
        }
      } on StorageFailure {
        rethrow;
      } catch (e) {
        throw StorageFailure(
          message: 'Failed to copy attached media into Downloads/$appFolderName.',
          cause: e,
        );
      } finally {
        if (await stagedFile.exists()) {
          await stagedFile.delete();
        }
      }
    }

    return List<String>.unmodifiable(persistedLinks);
  }

  /// Encodes [entries] with RFC-4180 CSV escaping (`CsvEncoder`) so commas,
  /// quotes, and multiline descriptions never corrupt columns, then saves
  /// `feedback_export_<timestamp>.csv` into `Downloads/FeedbackCollector`.
  Future<ExportResult> exportCsvToDownloads(List<FeedbackEntry> entries) async {
    if (entries.isEmpty) {
      throw const StorageFailure(
        message: 'There are no feedback entries available to export.',
        code: 'empty_dataset',
      );
    }

    File? tempFile;
    try {
      final rows = <List<dynamic>>[
        FeedbackEntry.csvHeaders,
        ...entries.map((entry) => entry.toCsvRow()),
      ];
      final csvPayload = const CsvEncoder().convert(rows);

      final timestamp =
          DateFormat('yyyyMMdd_HHmmss').format(DateTime.now().toUtc());
      final fileName = 'feedback_export_$timestamp.csv';

      final tempDir = await getTemporaryDirectory();
      tempFile = File(p.join(tempDir.path, fileName));
      await tempFile.writeAsString(csvPayload, flush: true);

      if (Platform.isAndroid) {
        await _ensureMediaStoreReady();
        final saveInfo = await _mediaStore.saveFile(
          tempFilePath: tempFile.path,
          dirType: DirType.download,
          dirName: DirName.download,
        );

        if (saveInfo == null) {
          throw const StorageFailure(
            message: 'MediaStore failed to persist the CSV file to Downloads.',
            code: 'mediastore_null_result',
          );
        }

        return ExportResult(
          fileName: saveInfo.name,
          locationUri: saveInfo.uri.toString(),
          recordCount: entries.length,
        );
      }

      // Non-Android fallback (desktop/test environments).
      final docsDir = await getApplicationDocumentsDirectory();
      final targetDir = Directory(p.join(docsDir.path, appFolderName));
      await targetDir.create(recursive: true);
      final fallbackFile = File(p.join(targetDir.path, fileName));
      await tempFile.copy(fallbackFile.path);
      return ExportResult(
        fileName: fileName,
        locationUri: fallbackFile.path,
        recordCount: entries.length,
      );
    } on StorageFailure {
      rethrow;
    } catch (e) {
      throw StorageFailure(
        message: 'Unable to export feedback CSV to Downloads/$appFolderName.',
        cause: e,
      );
    } finally {
      if (tempFile != null && await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  }
}
