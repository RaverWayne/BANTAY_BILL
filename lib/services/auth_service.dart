// ignore_for_file: constant_identifier_names
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../Models/user_model.dart';
import 'logging_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email'],
  );

  static const String _SOURCE = 'AuthService';

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserModel?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = result.user;
      if (user != null) {
        try {
          await user.reload();
          user = _auth.currentUser;
        } catch (e) {
          LoggingService.error(
            'Error reloading user',
            source: _SOURCE,
            error: e,
          );
        }

        return UserModel(
          uid: user?.uid ?? '',
          email: user?.email ?? '',
          displayName: user?.displayName ?? 'User',
          createdAt: DateTime.now(),
        );
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      LoggingService.error(
        'Unexpected error during sign in',
        source: _SOURCE,
        error: e,
      );
    }

    return null;
  }

  Future<UserModel?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        return null;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential result =
          await _auth.signInWithCredential(credential);

      final User? user = result.user;
      if (user == null) return null;

      return UserModel(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? 'User',
        createdAt: DateTime.now(),
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      LoggingService.error(
        'Unexpected error during Google sign in',
        source: _SOURCE,
        error: e,
      );
      rethrow;
    }
  }

  Future<UserModel?> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = result.user;

      if (user != null) {
        try {
          await user.sendEmailVerification();
          LoggingService.info(
            'Verification email sent to: $email',
            source: _SOURCE,
          );
        } catch (e) {
          LoggingService.warning(
            'Failed to send verification email',
            source: _SOURCE,
            error: e,
          );
        }

        return UserModel(
          uid: user.uid,
          email: email,
          displayName: displayName,
          createdAt: DateTime.now(),
        );
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      LoggingService.error(
        'Unexpected error during registration',
        source: _SOURCE,
        error: e,
      );
      rethrow;
    }

    return null;
  }

  Future<bool> isEmailVerified() async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return false;

      await user.reload();
      user = _auth.currentUser;

      return user?.emailVerified ?? false;
    } catch (e) {
      LoggingService.error(
        'Error checking verification',
        source: _SOURCE,
        error: e,
      );
      return _auth.currentUser?.emailVerified ?? false;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await _googleSignIn.signOut();
    LoggingService.info('User signed out', source: _SOURCE);
  }

  Future<void> sendEmailVerification() async {
    User? user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      try {
        await user.sendEmailVerification();
        LoggingService.info('Verification email resent', source: _SOURCE);
      } catch (e) {
        LoggingService.error(
          'Failed to resend verification',
          source: _SOURCE,
          error: e,
        );
        rethrow;
      }
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      LoggingService.info(
        'Password reset email sent to: $email',
        source: _SOURCE,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    } catch (e) {
      LoggingService.error(
        'Failed to send password reset email',
        source: _SOURCE,
        error: e,
      );
      rethrow;
    }
  }
  
Future<void> updateDisplayName(String displayName) async {
  try {
    final user = _auth.currentUser;
    if (user == null) throw 'No authenticated user found';

    await user.updateDisplayName(displayName);
    await user.reload();

    LoggingService.info(
      'Display name updated successfully',
      source: _SOURCE,
    );
  } on FirebaseAuthException catch (e) {
    throw _handleAuthError(e);
  } catch (e) {
    LoggingService.error(
      'Failed to update display name',
      source: _SOURCE,
      error: e,
    );
    rethrow;
  }
}

  String _handleAuthError(dynamic e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'weak-password':
          return 'Password is too weak';
        case 'email-already-in-use':
          return 'Email already registered';
        case 'user-not-found':
          return 'No user found with this email';
        case 'wrong-password':
          return 'Incorrect password';
        case 'invalid-email':
          return 'Invalid email address';
        case 'account-exists-with-different-credential':
          return 'An account already exists with a different sign-in method.';
        case 'popup-closed-by-user':
          return 'Google sign-in was cancelled.';
        default:
          LoggingService.warning(
            'Unknown Firebase auth error: ${e.message}',
            source: _SOURCE,
          );
          return 'Authentication error: ${e.message}';
      }
    }
    return 'An unexpected error occurred';
  }
}