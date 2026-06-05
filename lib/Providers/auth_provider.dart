import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../Models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/logging_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  UserModel? _user;
  bool _isLoading = true;
  String _errorMessage = '';

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  AuthProvider() {
    _initAuthListener();
  }

  void _initAuthListener() {
    _authService.authStateChanges.listen((User? firebaseUser) async {
      try {
        if (firebaseUser != null) {
          await firebaseUser.reload();
          firebaseUser = _authService.currentUser;
        }

        if (firebaseUser != null && firebaseUser.emailVerified) {
          _user = await _firestoreService.getUserData(firebaseUser.uid);
          _user ??= UserModel(
            uid: firebaseUser.uid,
            email: firebaseUser.email ?? '',
            displayName: firebaseUser.displayName ?? 'User',
            createdAt: DateTime.now(),
          );
        } else {
          _user = null;
        }
      } catch (e) {
        LoggingService.error(
          'Error in auth listener',
          source: 'AuthProvider',
          error: e,
        );
        _user = null;
      }

      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> forceReloadUser() async {
    try {
      User? user = _authService.currentUser;
      if (user != null) {
        await user.reload();
        LoggingService.info(
          'User reloaded successfully',
          source: 'AuthProvider',
        );
      }
    } catch (e) {
      LoggingService.error(
        'Error reloading user',
        source: 'AuthProvider',
        error: e,
      );
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _errorMessage = '';
    _isLoading = true;
    notifyListeners();

    try {
      UserModel? newUser = await _authService.registerWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );

      if (newUser != null) {
        try {
          await _firestoreService.saveUserData(newUser);
        } catch (e) {
          LoggingService.error(
            'Firestore save failed',
            source: 'AuthProvider',
            error: e,
          );
        }

        _isLoading = false;
        notifyListeners();
        return true;
      }

      _errorMessage = 'Registration failed. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _errorMessage = '';
    _isLoading = true;
    notifyListeners();

    try {
      UserModel? user = await _authService.signInWithEmail(
        email: email,
        password: password,
      );

      if (user != null) {
        bool isVerified = await _authService.isEmailVerified();

        if (!isVerified) {
          _errorMessage =
              'Please verify your email first.\nCheck your inbox for the verification link.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        _user = user;
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _errorMessage = 'Invalid email or password';
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> resendVerificationEmail() async {
    try {
      await _authService.sendEmailVerification();
      LoggingService.info(
        'Verification email resent',
        source: 'AuthProvider',
      );
    } catch (e) {
      _errorMessage = 'Failed to resend email. Try again.';
      LoggingService.error(
        'Resend failed',
        source: 'AuthProvider',
        error: e,
      );
      notifyListeners();
    }
  }

  Future<bool> checkEmailVerification() async {
    try {
      return await _authService.isEmailVerified();
    } catch (e) {
      LoggingService.error(
        'Error checking verification',
        source: 'AuthProvider',
        error: e,
      );
      return false;
    }
  }

  Future<bool> checkEmailVerificationWithRefresh() async {
    try {
      User? firebaseUser = _authService.currentUser;
      if (firebaseUser == null) return false;

      await firebaseUser.reload();
      firebaseUser = _authService.currentUser;

      final bool isVerified = firebaseUser?.emailVerified ?? false;

      if (isVerified && firebaseUser != null) {
        _user = await _firestoreService.getUserData(firebaseUser.uid);
        _user ??= UserModel(
          uid: firebaseUser.uid,
          email: firebaseUser.email ?? '',
          displayName: firebaseUser.displayName ?? 'User',
          createdAt: DateTime.now(),
        );
        notifyListeners();
      }

      return isVerified;
    } catch (e) {
      LoggingService.error(
        'Error in verification refresh',
        source: 'AuthProvider',
        error: e,
      );
      return false;
    }
  }

Future<bool> sendPasswordReset(String email) async {
  _errorMessage = '';

  try {
    await _authService.sendPasswordResetEmail(email);
    return true;
  } catch (e) {
    _errorMessage = e.toString();
    notifyListeners();
    return false;
  }
}

Future<bool> signInWithGoogle() async {
  _errorMessage = '';
  _isLoading = true;
  notifyListeners();

  try {
    final UserModel? googleUser = await _authService.signInWithGoogle();

    if (googleUser != null) {
      try {
        await _firestoreService.saveUserData(googleUser);
      } catch (e) {
        LoggingService.error(
          'Firestore save failed for Google user',
          source: 'AuthProvider',
          error: e,
        );
      }

      _user = googleUser;
      _isLoading = false;
      notifyListeners();
      return true;
    }

    _errorMessage = 'Google sign-in was cancelled.';
    _isLoading = false;
    notifyListeners();
    return false;
  } catch (e) {
    _errorMessage = e.toString();
    _isLoading = false;
    notifyListeners();
    return false;
  }
}

Future<bool> updateProfile({
  required String displayName,
}) async {
  _errorMessage = '';
  _isLoading = true;
  notifyListeners();

  try {
    final firebaseUser = _authService.currentUser;
    if (firebaseUser == null) {
      _errorMessage = 'No authenticated user found.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    await _authService.updateDisplayName(displayName);

    await _firestoreService.updateUserData(firebaseUser.uid, {
      'displayName': displayName,
    });

    _user = await _firestoreService.getUserData(firebaseUser.uid);
    _user ??= UserModel(
      uid: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      displayName: displayName,
      createdAt: DateTime.now(),
    );

    _isLoading = false;
    notifyListeners();
    return true;
  } catch (e) {
    _errorMessage = e.toString();
    _isLoading = false;
    notifyListeners();
    return false;
  }
}

  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = '';
    notifyListeners();
  }
}