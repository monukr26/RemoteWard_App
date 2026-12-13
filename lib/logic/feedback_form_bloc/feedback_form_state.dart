part of 'feedback_form_bloc.dart';

enum FeedbackFormStatus {
  editing,
  pickingMedia,
  submitting,
  submitted,
  failure,
}

class FeedbackFormState extends Equatable {
  const FeedbackFormState({
    this.userName = '',
    this.userEmail = '',
    this.userContact = '',
    this.bugTitle = '',
    this.bugDescription = '',
    this.mediaPaths = const [],
    this.status = FeedbackFormStatus.editing,
    this.submittedEntry,
    this.failure,
  });

  final String userName;
  final String userEmail;
  final String userContact;
  final String bugTitle;
  final String bugDescription;
  final List<String> mediaPaths;
  final FeedbackFormStatus status;
  final FeedbackEntry? submittedEntry;
  final Failure? failure;

  FeedbackFormState copyWith({
    String? userName,
    String? userEmail,
    String? userContact,
    String? bugTitle,
    String? bugDescription,
    List<String>? mediaPaths,
    FeedbackFormStatus? status,
    FeedbackEntry? submittedEntry,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return FeedbackFormState(
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userContact: userContact ?? this.userContact,
      bugTitle: bugTitle ?? this.bugTitle,
      bugDescription: bugDescription ?? this.bugDescription,
      mediaPaths: mediaPaths ?? this.mediaPaths,
      status: status ?? this.status,
      submittedEntry: submittedEntry ?? this.submittedEntry,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [
        userName,
        userEmail,
        userContact,
        bugTitle,
        bugDescription,
        mediaPaths,
        status,
        submittedEntry,
        failure,
      ];
}
