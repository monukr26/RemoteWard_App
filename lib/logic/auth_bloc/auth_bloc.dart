import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/failures.dart';
import '../../core/services/auth_service.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// Manages Firebase & Google Sign-In session lifecycle.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthService authService})
      : _authService = authService,
        super(const AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthGoogleSignInRequested>(_onGoogleSignInRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
  }

  final AuthService _authService;

  void _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) {
    final currentUser = _authService.currentUser;
    if (currentUser != null) {
      emit(AuthAuthenticated(currentUser));
    } else {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _authService.signInWithGoogle();
      emit(AuthAuthenticated(user));
    } on AuthFailure catch (failure) {
      emit(AuthError(failure));
    } catch (e) {
      emit(
        AuthError(
          AuthFailure(
            message: 'Unable to complete Google Sign-In.',
            cause: e,
          ),
        ),
      );
    }
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _authService.signOut();
      emit(const AuthUnauthenticated());
    } on AuthFailure catch (failure) {
      emit(AuthError(failure));
    } catch (e) {
      emit(
        AuthError(
          AuthFailure(
            message: 'Unable to sign out.',
            cause: e,
          ),
        ),
      );
    }
  }
}
