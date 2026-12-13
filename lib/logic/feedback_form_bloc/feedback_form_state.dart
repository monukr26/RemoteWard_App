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
    this.reporterName = '',
    this.reporterEmail = '',
    this.category = FeedbackCategory.bug,
    this.severity = FeedbackSeverity.medium,
    this.title = '',
    this.description = '',
    this.stepsToReproduce = '',
    this.mediaPaths = const [],
    this.status = FeedbackFormStatus.editing,
    this.submittedEntry,
    this.failure,
  });

  final String reporterName;
  final String reporterEmail;
  final FeedbackCategory category;
  final FeedbackSeverity severity;
  final String title;
  final String description;
  final String stepsToReproduce;
  final List<String> mediaPaths;
  final FeedbackFormStatus status;
  final FeedbackEntry? submittedEntry;
  final Failure? failure;

  FeedbackFormState copyWith({
    String? reporterName,
    String? reporterEmail,
    FeedbackCategory? category,
    FeedbackSeverity? severity,
    String? title,
    String? description,
    String? stepsToReproduce,
    List<String>? mediaPaths,
    FeedbackFormStatus? status,
    FeedbackEntry? submittedEntry,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return FeedbackFormState(
      reporterName: reporterName ?? this.reporterName,
      reporterEmail: reporterEmail ?? this.reporterEmail,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      title: title ?? this.title,
      description: description ?? this.description,
      stepsToReproduce: stepsToReproduce ?? this.stepsToReproduce,
      mediaPaths: mediaPaths ?? this.mediaPaths,
      status: status ?? this.status,
      submittedEntry: submittedEntry ?? this.submittedEntry,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [
        reporterName,
        reporterEmail,
        category,
        severity,
        title,
        description,
        stepsToReproduce,
        mediaPaths,
        status,
        submittedEntry,
        failure,
      ];
}
