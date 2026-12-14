part of 'feedback_form_bloc.dart';

sealed class FeedbackFormEvent extends Equatable {
  const FeedbackFormEvent();

  @override
  List<Object?> get props => [];
}

final class FeedbackUserDetailsUpdated extends FeedbackFormEvent {
  const FeedbackUserDetailsUpdated({
    required this.userName,
    required this.userEmail,
    required this.userContact,
  });

  final String userName;
  final String userEmail;
  final String userContact;

  @override
  List<Object?> get props => [userName, userEmail, userContact];
}

final class FeedbackBugDescriptionUpdated extends FeedbackFormEvent {
  const FeedbackBugDescriptionUpdated({
    required this.bugTitle,
    required this.bugDescription,
  });

  final String bugTitle;
  final String bugDescription;

  @override
  List<Object?> get props => [bugTitle, bugDescription];
}

final class FeedbackGalleryImagesRequested extends FeedbackFormEvent {
  const FeedbackGalleryImagesRequested();
}

final class FeedbackCameraCaptureRequested extends FeedbackFormEvent {
  const FeedbackCameraCaptureRequested();
}

final class FeedbackVideoPickRequested extends FeedbackFormEvent {
  const FeedbackVideoPickRequested();
}

final class FeedbackMediaRemoved extends FeedbackFormEvent {
  const FeedbackMediaRemoved(this.path);

  final String path;

  @override
  List<Object?> get props => [path];
}

final class FeedbackSubmitted extends FeedbackFormEvent {
  const FeedbackSubmitted({
    required this.deviceOwnerName,
    required this.deviceOwnerEmail,
  });

  final String deviceOwnerName;
  final String deviceOwnerEmail;

  @override
  List<Object?> get props => [deviceOwnerName, deviceOwnerEmail];
}

final class FeedbackFormReset extends FeedbackFormEvent {
  const FeedbackFormReset();
}

/// Alias matching the ResetFeedbackForm naming convention.
typedef ResetFeedbackForm = FeedbackFormReset;
