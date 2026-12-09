import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

class AuthController extends ChangeNotifier {
  final AuthService _authService;

  late final StreamSubscription<User?> _userSubscription;

  User? _currentUser;
  bool _isInitializing = true;
  bool _isLoading = false;
  bool _isDisposed = false;
  String? _errorMessage;

  AuthController({AuthService? authService})
    : _authService = authService ?? AuthService() {
    _currentUser = _authService.currentUser;

    _userSubscription = _authService.userChanges.listen(
      (user) {
        _currentUser = user;
        _isInitializing = false;
        _notifySafely();
      },
      onError: (Object error) {
        _isInitializing = false;
        _errorMessage = _getErrorMessage(error);
        _notifySafely();
      },
    );
  }

  User? get currentUser => _currentUser;

  bool get isAuthenticated => _currentUser != null;

  bool get isInitializing => _isInitializing;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  String get userId => _currentUser?.uid ?? '';

  String get userEmail => _currentUser?.email ?? '';

  String get userName {
    final name = _currentUser?.displayName?.trim() ?? '';

    return name.isNotEmpty ? name : 'Student';
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (_isLoading || _isInitializing || isAuthenticated) {
      return false;
    }

    if (name.trim().isEmpty) {
      _setError('Please enter your full name.');
      return false;
    }

    if (!_isValidEmail(email)) {
      _setError('Please enter a valid email address.');
      return false;
    }

    if (password.length < 6) {
      _setError('Password must have at least 6 characters.');
      return false;
    }

    _startLoading();

    try {
      await _authService.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
      );

      _currentUser = _authService.currentUser;

      return true;
    } catch (error) {
      _currentUser = _authService.currentUser;

      if (_currentUser != null) {
        _errorMessage = 'Your account was created, but your profile could not be fully updated.';

        return true;
      }

      _errorMessage = _getErrorMessage(error);

      return false;
    } finally {
      _stopLoading();
    }
  }

  Future<bool> login({required String email, required String password}) async {
    if (_isLoading || _isInitializing || isAuthenticated) {
      return false;
    }

    if (!_isValidEmail(email)) {
      _setError('Please enter a valid email address.');
      return false;
    }

    if (password.isEmpty) {
      _setError('Please enter your password.');
      return false;
    }

    _startLoading();

    try {
      await _authService.login(email: email.trim(), password: password);

      _currentUser = _authService.currentUser;

      return true;
    } catch (error) {
      _errorMessage = _getErrorMessage(error);

      return false;
    } finally {
      _stopLoading();
    }
  }

  Future<bool> logout() async {
    if (_isLoading || _isInitializing || !isAuthenticated) {
      return false;
    }

    _startLoading();

    try {
      await _authService.logout();

      _currentUser = null;

      return true;
    } catch (error) {
      _errorMessage = _getErrorMessage(error);

      return false;
    } finally {
      _stopLoading();
    }
  }

  void clearError() {
    if (_errorMessage == null) {
      return;
    }

    _errorMessage = null;
    _notifySafely();
  }

  bool _isValidEmail(String email) {
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    return emailPattern.hasMatch(email.trim());
  }

  void _startLoading() {
    _isLoading = true;
    _errorMessage = null;
    _notifySafely();
  }

  void _stopLoading() {
    _isLoading = false;
    _notifySafely();
  }

  void _setError(String message) {
    _errorMessage = message;
    _notifySafely();
  }

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  String _getErrorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Please enter a valid email address.';

        case 'email-already-in-use':
          return 'An account already exists with this email address.';

        case 'weak-password':
          return 'Please choose a stronger password.';

        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
          return 'Incorrect email address or password.';

        case 'user-disabled':
          return 'This account has been disabled.';

        case 'network-request-failed':
          return 'Please check your internet connection and try again.';

        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';

        case 'operation-not-allowed':
          return 'Email and password authentication is not available.';

        case 'requires-recent-login':
          return 'Please sign in again to continue.';

        default:
          return 'Authentication failed. Please try again.';
      }
    }

    return 'Something went wrong. Please try again.';
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_userSubscription.cancel());
    super.dispose();
  }
}
