import 'dart:io';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/models/feedback_entry.dart';
import '../errors/failures.dart';

/// Result metadata returned after exporting feedback CSV to MediaStore Downloads.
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

/// Low-level service responsible for CSV generation and Android Scoped Storage
/// persistence into the public Downloads directory via `media_store_plus`.
class StorageService {
  StorageService({MediaStore? mediaStore})
      : _mediaStore = mediaStore ?? MediaStore();

  static const String exportFolderName = 'RemoewardFeedback';

  final MediaStore _mediaStore;
  bool _initialized = false;

  Future<void> _ensureMediaStoreReady() async {
    if (_initialized) return;
    MediaStore.appFolder = exportFolderName;
    if (Platform.isAndroid) {
      await MediaStore.ensureInitialized();
    }
    _initialized = true;
  }

  /// Encodes [entries] into RFC-4180 CSV and writes to MediaStore Downloads.
  Future<ExportResult> exportFeedbackCsv(List<FeedbackEntry> entries) async {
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
      final csvPayload = csv.encode(rows);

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

      // Non-Android fallback (e.g., tests or desktop verification).
      final docsDir = await getApplicationDocumentsDirectory();
      final fallbackFile = File(p.join(docsDir.path, fileName));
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
        message: 'Unable to export feedback CSV to device Downloads.',
        cause: e,
      );
    } finally {
      if (tempFile != null && await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  }
}
