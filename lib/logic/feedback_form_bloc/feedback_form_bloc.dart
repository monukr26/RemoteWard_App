import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/failures.dart';
import '../../core/services/media_service.dart';
import '../../data/models/feedback_entry.dart';
import '../../data/repositories/feedback_repository.dart';

part 'feedback_form_event.dart';
part 'feedback_form_state.dart';

/// Orchestrates the multi-step feedback collection flow and submission.
class FeedbackFormBloc extends Bloc<FeedbackFormEvent, FeedbackFormState> {
  FeedbackFormBloc({
    required FeedbackRepository feedbackRepository,
    required MediaService mediaService,
  })  : _feedbackRepository = feedbackRepository,
        _mediaService = mediaService,
        super(const FeedbackFormState()) {
    on<FeedbackUserDetailsUpdated>(_onUserDetailsUpdated);
    on<FeedbackBugDescriptionUpdated>(_onBugDescriptionUpdated);
    on<FeedbackGalleryImagesRequested>(_onGalleryImagesRequested);
    on<FeedbackCameraCaptureRequested>(_onCameraCaptureRequested);
    on<FeedbackVideoPickRequested>(_onVideoPickRequested);
    on<FeedbackMediaRemoved>(_onMediaRemoved);
    on<FeedbackSubmitted>(_onSubmitted);
    on<FeedbackFormReset>(_onFormReset);
  }

  final FeedbackRepository _feedbackRepository;
  final MediaService _mediaService;

  void _onUserDetailsUpdated(
    FeedbackUserDetailsUpdated event,
    Emitter<FeedbackFormState> emit,
  ) {
    emit(
      state.copyWith(
        userName: event.userName.trim(),
        userEmail: event.userEmail.trim(),
        userContact: event.userContact.trim(),
        status: FeedbackFormStatus.editing,
        clearFailure: true,
      ),
    );
  }

  void _onBugDescriptionUpdated(
    FeedbackBugDescriptionUpdated event,
    Emitter<FeedbackFormState> emit,
  ) {
    emit(
      state.copyWith(
        bugTitle: event.bugTitle.trim(),
        bugDescription: event.bugDescription.trim(),
        status: FeedbackFormStatus.editing,
        clearFailure: true,
      ),
    );
  }

  Future<void> _onGalleryImagesRequested(
    FeedbackGalleryImagesRequested event,
    Emitter<FeedbackFormState> emit,
  ) async {
    emit(
      state.copyWith(
        status: FeedbackFormStatus.pickingMedia,
        clearFailure: true,
      ),
    );
    try {
      final picked = await _mediaService.pickGalleryImages();
      final updated = {...state.mediaPaths, ...picked}.toList();
      emit(
        state.copyWith(
          mediaPaths: updated,
          status: FeedbackFormStatus.editing,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: FeedbackFormStatus.failure,
          failure: failure,
        ),
      );
    }
  }

  Future<void> _onCameraCaptureRequested(
    FeedbackCameraCaptureRequested event,
    Emitter<FeedbackFormState> emit,
  ) async {
    emit(
      state.copyWith(
        status: FeedbackFormStatus.pickingMedia,
        clearFailure: true,
      ),
    );
    try {
      final path = await _mediaService.captureFromCamera();
      final updated = path != null && !state.mediaPaths.contains(path)
          ? [...state.mediaPaths, path]
          : state.mediaPaths;
      emit(
        state.copyWith(
          mediaPaths: updated,
          status: FeedbackFormStatus.editing,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: FeedbackFormStatus.failure,
          failure: failure,
        ),
      );
    }
  }

  Future<void> _onVideoPickRequested(
    FeedbackVideoPickRequested event,
    Emitter<FeedbackFormState> emit,
  ) async {
    emit(
      state.copyWith(
        status: FeedbackFormStatus.pickingMedia,
        clearFailure: true,
      ),
    );
    try {
      final path = await _mediaService.pickVideoFromGallery();
      final updated = path != null && !state.mediaPaths.contains(path)
          ? [...state.mediaPaths, path]
          : state.mediaPaths;
      emit(
        state.copyWith(
          mediaPaths: updated,
          status: FeedbackFormStatus.editing,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: FeedbackFormStatus.failure,
          failure: failure,
        ),
      );
    }
  }

  void _onMediaRemoved(
    FeedbackMediaRemoved event,
    Emitter<FeedbackFormState> emit,
  ) {
    final updated = state.mediaPaths.where((p) => p != event.path).toList();
    emit(
      state.copyWith(
        mediaPaths: updated,
        status: FeedbackFormStatus.editing,
      ),
    );
  }

  Future<void> _onSubmitted(
    FeedbackSubmitted event,
    Emitter<FeedbackFormState> emit,
  ) async {
    emit(
      state.copyWith(
        status: FeedbackFormStatus.submitting,
        clearFailure: true,
      ),
    );
    try {
      final persisted = await _feedbackRepository.submitFeedback(
        deviceOwnerName: event.deviceOwnerName,
        deviceOwnerEmail: event.deviceOwnerEmail,
        userName: state.userName,
        userEmail: state.userEmail,
        userContact: state.userContact,
        bugTitle: state.bugTitle,
        bugDescription: state.bugDescription,
        mediaPaths: state.mediaPaths,
      );
      emit(
        state.copyWith(
          status: FeedbackFormStatus.submitted,
          submittedEntry: persisted,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: FeedbackFormStatus.failure,
          failure: failure,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: FeedbackFormStatus.failure,
          failure: DbFailure(
            message: 'Unexpected error while submitting feedback.',
            cause: e,
          ),
        ),
      );
    }
  }

  void _onFormReset(
    FeedbackFormReset event,
    Emitter<FeedbackFormState> emit,
  ) {
    emit(const FeedbackFormState());
  }
}
