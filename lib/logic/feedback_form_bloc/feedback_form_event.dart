part of 'feedback_form_bloc.dart';

sealed class FeedbackFormEvent extends Equatable {
  const FeedbackFormEvent();

  @override
  List<Object?> get props => [];
}

final class FeedbackUserDetailsUpdated extends FeedbackFormEvent {
  const FeedbackUserDetailsUpdated({
    required this.reporterName,
    required this.reporterEmail,
    required this.category,
    required this.severity,
  });

  final String reporterName;
  final String reporterEmail;
  final FeedbackCategory category;
  final FeedbackSeverity severity;

  @override
  List<Object?> get props => [reporterName, reporterEmail, category, severity];
}

final class FeedbackBugDescriptionUpdated extends FeedbackFormEvent {
  const FeedbackBugDescriptionUpdated({
    required this.title,
    required this.description,
    this.stepsToReproduce,
  });

  final String title;
  final String description;
  final String? stepsToReproduce;

  @override
  List<Object?> get props => [title, description, stepsToReproduce];
}

final class FeedbackGalleryImagesRequested extends FeedbackFormEvent {
  const FeedbackGalleryImagesRequested();
}

final class FeedbackCameraCaptureRequested extends FeedbackFormEvent {
  const FeedbackCameraCaptureRequested();
}

final class FeedbackMediaRemoved extends FeedbackFormEvent {
  const FeedbackMediaRemoved(this.path);

  final String path;

  @override
  List<Object?> get props => [path];
}

final class FeedbackSubmitted extends FeedbackFormEvent {
  const FeedbackSubmitted({required this.userId});

  final String userId;

  @override
  List<Object?> get props => [userId];
}

final class FeedbackFormReset extends FeedbackFormEvent {
  const FeedbackFormReset();
}
