import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../errors/failures.dart';

/// Lightweight authenticated user identity decoupled from Firebase SDK types.
class AuthenticatedUser extends Equatable {
  const AuthenticatedUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
  });

  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;

  factory AuthenticatedUser.fromFirebaseUser(User user) {
    return AuthenticatedUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? 'User',
      photoUrl: user.photoURL,
    );
  }

  @override
  List<Object?> get props => [uid, email, displayName, photoUrl];
}

/// Low-level service encapsulating Firebase Auth and Google Sign-In.
class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
  })  : _firebaseAuth = firebaseAuth,
        _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  /// Web OAuth 2.0 Client ID from Firebase / Google Cloud project so Android
  /// Credential Manager issues an ID token accepted by FirebaseAuth.
  static const String _serverClientId =
      '1098573287765-vevkq330j3p9bnsutj925ihpv2v2ooj7.apps.googleusercontent.com';

  final FirebaseAuth? _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  bool _googleSignInInitialized = false;

  FirebaseAuth get _auth {
    if (_firebaseAuth != null) return _firebaseAuth;
    if (Firebase.apps.isEmpty) {
      throw const AuthFailure(
        message:
            'Firebase is not configured. Add google-services.json and initialize Firebase.',
        code: 'firebase_not_initialized',
      );
    }
    return FirebaseAuth.instance;
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) return;
    await _googleSignIn.initialize(serverClientId: _serverClientId);
    _googleSignInInitialized = true;
  }

  /// Returns the currently signed-in user if Firebase is initialized, else null.
  AuthenticatedUser? get currentUser {
    if (_firebaseAuth == null && Firebase.apps.isEmpty) {
      return null;
    }
    final user = _auth.currentUser;
    return user != null ? AuthenticatedUser.fromFirebaseUser(user) : null;
  }

  /// Signs in interactively with Google and exchanges the ID token with Firebase.
  Future<AuthenticatedUser> signInWithGoogle() async {
    try {
      await _ensureGoogleSignInInitialized();
      final googleAccount = await _googleSignIn.authenticate();
      final idToken = googleAccount.authentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailure(
          message: 'Google Sign-In did not return a valid ID token.',
          code: 'missing_id_token',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await _auth.signInWithCredential(credential);
      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        throw const AuthFailure(
          message: 'Firebase sign-in completed without a user profile.',
          code: 'null_firebase_user',
        );
      }
      return AuthenticatedUser.fromFirebaseUser(firebaseUser);
    } on AuthFailure {
      rethrow;
    } on GoogleSignInException catch (e) {
      throw AuthFailure(
        message: e.description ?? 'Google Sign-In was cancelled or failed.',
        code: e.code.name,
        cause: e,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(
        message: e.message ?? 'Firebase authentication failed.',
        code: e.code,
        cause: e,
      );
    } catch (e) {
      throw AuthFailure(
        message: 'Unexpected authentication failure.',
        cause: e,
      );
    }
  }

  /// Signs out from both Firebase Auth and Google Sign-In.
  Future<void> signOut() async {
    try {
      await _ensureGoogleSignInInitialized();
      await Future.wait([
        _googleSignIn.signOut(),
        if (_firebaseAuth != null || Firebase.apps.isNotEmpty) _auth.signOut(),
      ]);
    } catch (e) {
      throw AuthFailure(
        message: 'Failed to sign out cleanly.',
        cause: e,
      );
    }
  }
}
