import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/failures.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/storage_service.dart';
import '../../data/repositories/feedback_repository.dart';

part 'export_state.dart';

/// Cubit that gates CSV exports behind biometric verification and persists the
/// generated file to Android MediaStore Downloads.
class ExportCubit extends Cubit<ExportState> {
  ExportCubit({
    required BiometricService biometricService,
    required FeedbackRepository feedbackRepository,
  })  : _biometricService = biometricService,
        _feedbackRepository = feedbackRepository,
        super(const ExportInitial());

  final BiometricService _biometricService;
  final FeedbackRepository _feedbackRepository;

  /// Prompts for biometric/device verification, then exports all feedback rows.
  Future<void> exportWithBiometricGate() async {
    emit(const ExportAuthenticating());
    try {
      await _biometricService.authenticate(
        reason: 'Authenticate to export feedback data to Downloads.',
      );
      emit(const ExportInProgress());
      final result = await _feedbackRepository.exportFeedbackToDownloads();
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
