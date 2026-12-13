part of 'export_cubit.dart';

sealed class ExportState extends Equatable {
  const ExportState();

  @override
  List<Object?> get props => [];
}

final class ExportInitial extends ExportState {
  const ExportInitial();
}

final class ExportAuthenticating extends ExportState {
  const ExportAuthenticating();
}

final class ExportInProgress extends ExportState {
  const ExportInProgress();
}

final class ExportSuccess extends ExportState {
  const ExportSuccess(this.result);

  final ExportResult result;

  @override
  List<Object?> get props => [result];
}

final class ExportError extends ExportState {
  const ExportError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
