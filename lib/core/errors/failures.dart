import 'package:equatable/equatable.dart';

/// Base sealed class for all typed domain and infrastructure failures.
sealed class Failure extends Equatable {
  const Failure({
    required this.message,
    this.code,
    this.cause,
  });

  /// Human-readable error message safe for UI presentation or logging.
  final String message;

  /// Optional machine-readable error code (e.g., Firebase or platform code).
  final String? code;

  /// Optional underlying exception or error object for diagnostics.
  final Object? cause;

  @override
  List<Object?> get props => [message, code, cause];
}

/// Failure occurring during Firebase Auth or Google Sign-In operations.
final class AuthFailure extends Failure {
  const AuthFailure({
    required super.message,
    super.code,
    super.cause,
  });
}

/// Failure occurring during Scoped Storage, MediaStore, or file export I/O.
final class StorageFailure extends Failure {
  const StorageFailure({
    required super.message,
    super.code,
    super.cause,
  });
}

/// Failure occurring during device biometric capability checks or prompts.
final class BiometricFailure extends Failure {
  const BiometricFailure({
    required super.message,
    super.code,
    super.cause,
  });
}

/// Failure occurring during local SQLite database reads, writes, or migrations.
final class DbFailure extends Failure {
  const DbFailure({
    required super.message,
    super.code,
    super.cause,
  });
}
