import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/failures.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/storage_service.dart';
import '../../data/repositories/feedback_repository.dart';

part 'export_state.dart';

/// Cubit that gates CSV exports behind biometric owner verification and saves
/// the generated CSV file into `Downloads/FeedbackCollector`.
class ExportCubit extends Cubit<ExportState> {
  ExportCubit({
    required BiometricService biometricService,
    required FeedbackRepository feedbackRepository,
  })  : _biometricService = biometricService,
        _feedbackRepository = feedbackRepository,
        super(const ExportInitial());

  final BiometricService _biometricService;
  final FeedbackRepository _feedbackRepository;

  /// Authenticates the device owner and exports all stored feedback entries.
  Future<void> exportWithBiometricGate() async {
    emit(const ExportAuthenticating());
    try {
      await _biometricService.authenticateOwner(
        reason: 'Authenticate to export feedback data to Downloads.',
      );
      emit(const ExportInProgress());
      final result = await _feedbackRepository.exportCsvToDownloads();
      emit(ExportSuccess(result));
    } on Failure catch (failure) {
      emit(ExportError(failure));
    } catch (e) {
      emit(
        ExportError(
          StorageFailure(
            message: 'Unexpected failure while exporting feedback CSV.',
            cause: e,
          ),
        ),
      );
    }
  }

  void reset() => emit(const ExportInitial());
}
