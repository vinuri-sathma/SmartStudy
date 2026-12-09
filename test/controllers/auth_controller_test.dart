import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/controllers/auth_controller.dart';

import '../helpers/fake_auth_service.dart';

void main() {
  late FakeAuthService authService;
  late AuthController controller;

  bool controllerDisposed = false;

  const testEmail = 'student@example.com';
  const testPassword = 'StudyTest@123';
  const testName = 'Test Student';
  const testUid = 'student_001';

  Future<void> flushEvents() async {
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> initializeController({FakeAuthUser? initialUser}) async {
    authService = FakeAuthService(initialUser: initialUser);

    controller = AuthController(authService: authService);

    controllerDisposed = false;

    await flushEvents();
  }

  void addTestUser() {
    authService.addTestUser(
      uid: testUid,
      name: testName,
      email: testEmail,
      password: testPassword,
    );
  }

  Future<bool> registerUser() {
    return controller.register(
      name: testName,
      email: testEmail,
      password: testPassword,
    );
  }

  Future<bool> loginUser() {
    return controller.login(email: testEmail, password: testPassword);
  }

  Future<void> authenticateUser() async {
    addTestUser();

    expect(await loginUser(), isTrue);

    await flushEvents();
  }

  setUp(() async {
    await initializeController();
  });

  tearDown(() async {
    if (!controllerDisposed) {
      controller.dispose();
    }

    await authService.dispose();
  });

  group('Authentication Initialization', () {
    test('Initializes without an authenticated user', () {
      expect(controller.isInitializing, isFalse);
      expect(controller.isAuthenticated, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.currentUser, isNull);
      expect(controller.hasError, isFalse);
    });

    test('Returns default profile values without a user', () {
      expect(controller.userId, isEmpty);
      expect(controller.userEmail, isEmpty);
      expect(controller.userName, 'Student');
    });

    test('Restores an existing authenticated user', () async {
      controller.dispose();
      await authService.dispose();

      await initializeController(
        initialUser: FakeAuthUser(
          uid: testUid,
          email: testEmail,
          displayName: testName,
        ),
      );

      expect(controller.isInitializing, isFalse);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.userId, testUid);
      expect(controller.userEmail, testEmail);
      expect(controller.userName, testName);
    });

    test('Uses default name when display name is unavailable', () async {
      authService.setCurrentUser(FakeAuthUser(uid: testUid, email: testEmail));

      await flushEvents();

      expect(controller.isAuthenticated, isTrue);
      expect(controller.userName, 'Student');
    });
  });

  group('Registration Validation', () {
    test('Rejects an empty full name', () async {
      final result = await controller.register(
        name: '   ',
        email: testEmail,
        password: testPassword,
      );

      expect(result, isFalse);
      expect(controller.hasError, isTrue);
      expect(controller.errorMessage, 'Please enter your full name.');
      expect(authService.registerCallCount, 0);
      expect(controller.isLoading, isFalse);
    });

    test('Rejects an invalid registration email', () async {
      final result = await controller.register(
        name: testName,
        email: 'invalid-email',
        password: testPassword,
      );

      expect(result, isFalse);
      expect(controller.errorMessage, 'Please enter a valid email address.');
      expect(authService.registerCallCount, 0);
    });

    test('Rejects a password shorter than six characters', () async {
      final result = await controller.register(
        name: testName,
        email: testEmail,
        password: '12345',
      );

      expect(result, isFalse);
      expect(
        controller.errorMessage,
        'Password must have at least 6 characters.',
      );
      expect(authService.registerCallCount, 0);
    });
  });

  group('Registration Functionality', () {
    test('Registers a valid new user successfully', () async {
      final result = await registerUser();

      expect(result, isTrue);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.currentUser, isNotNull);
      expect(controller.userName, testName);
      expect(controller.userEmail, testEmail);
      expect(controller.userId, isNotEmpty);
      expect(controller.hasError, isFalse);
      expect(controller.isLoading, isFalse);
      expect(authService.registerCallCount, 1);
    });

    test('Trims registration name and email', () async {
      final result = await controller.register(
        name: '  Test Student  ',
        email: '  student@example.com  ',
        password: testPassword,
      );

      expect(result, isTrue);
      expect(controller.userName, testName);
      expect(controller.userEmail, testEmail);
    });

    test('Rejects registration using an existing email', () async {
      addTestUser();

      final result = await registerUser();

      expect(result, isFalse);
      expect(controller.isAuthenticated, isFalse);
      expect(
        controller.errorMessage,
        'An account already exists with this email address.',
      );
      expect(controller.isLoading, isFalse);
      expect(authService.registerCallCount, 1);
    });

    test('Handles a profile update failure after account creation', () async {
      authService.profileUpdateError = FirebaseAuthException(
        code: 'network-request-failed',
      );

      final result = await registerUser();

      expect(result, isTrue);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.currentUser, isNotNull);
      expect(controller.hasError, isTrue);
      expect(
        controller.errorMessage,
        'Your account was created, but your profile could not be fully updated.',
      );
      expect(controller.userName, 'Student');
      expect(controller.isLoading, isFalse);
    });

    test('Prevents registration while already authenticated', () async {
      await authenticateUser();

      final result = await registerUser();

      expect(result, isFalse);
      expect(controller.isAuthenticated, isTrue);
      expect(authService.registerCallCount, 0);
    });
  });

  group('Login Validation', () {
    test('Rejects an invalid login email', () async {
      final result = await controller.login(
        email: 'invalid-email',
        password: testPassword,
      );

      expect(result, isFalse);
      expect(controller.errorMessage, 'Please enter a valid email address.');
      expect(authService.loginCallCount, 0);
    });

    test('Rejects an empty login password', () async {
      final result = await controller.login(email: testEmail, password: '');

      expect(result, isFalse);
      expect(controller.errorMessage, 'Please enter your password.');
      expect(authService.loginCallCount, 0);
    });
  });

  group('Login Functionality', () {
    test('Logs in with valid credentials', () async {
      addTestUser();

      final result = await loginUser();

      expect(result, isTrue);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.userId, testUid);
      expect(controller.userName, testName);
      expect(controller.userEmail, testEmail);
      expect(controller.hasError, isFalse);
      expect(controller.isLoading, isFalse);
      expect(authService.loginCallCount, 1);
    });

    test('Rejects an incorrect password', () async {
      addTestUser();

      final result = await controller.login(
        email: testEmail,
        password: 'WrongPassword',
      );

      expect(result, isFalse);
      expect(controller.isAuthenticated, isFalse);
      expect(controller.errorMessage, 'Incorrect email address or password.');
      expect(controller.isLoading, isFalse);
    });

    test('Rejects an unregistered email address', () async {
      final result = await loginUser();

      expect(result, isFalse);
      expect(controller.currentUser, isNull);
      expect(controller.errorMessage, 'Incorrect email address or password.');
    });

    test('Prevents login while already authenticated', () async {
      await authenticateUser();

      final result = await loginUser();

      expect(result, isFalse);
      expect(controller.isAuthenticated, isTrue);
      expect(authService.loginCallCount, 1);
    });
  });

  group('Logout Functionality', () {
    test('Logs out an authenticated user successfully', () async {
      await authenticateUser();

      final result = await controller.logout();

      expect(result, isTrue);
      expect(controller.isAuthenticated, isFalse);
      expect(controller.currentUser, isNull);
      expect(controller.userId, isEmpty);
      expect(controller.userEmail, isEmpty);
      expect(controller.userName, 'Student');
      expect(controller.isLoading, isFalse);
      expect(authService.logoutCallCount, 1);
    });

    test('Prevents logout without an authenticated user', () async {
      final result = await controller.logout();

      expect(result, isFalse);
      expect(authService.logoutCallCount, 0);
      expect(controller.isAuthenticated, isFalse);
    });

    test('Preserves authenticated user when logout fails', () async {
      await authenticateUser();

      authService.logoutError = FirebaseAuthException(
        code: 'network-request-failed',
      );

      final result = await controller.logout();

      expect(result, isFalse);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.userId, testUid);
      expect(
        controller.errorMessage,
        'Please check your internet connection and try again.',
      );
      expect(controller.isLoading, isFalse);
      expect(authService.logoutCallCount, 1);
    });

    test('Allows logout retry after a failed attempt', () async {
      await authenticateUser();

      authService.logoutError = FirebaseAuthException(
        code: 'network-request-failed',
      );

      expect(await controller.logout(), isFalse);

      authService.logoutError = null;

      expect(await controller.logout(), isTrue);

      expect(controller.isAuthenticated, isFalse);
      expect(controller.hasError, isFalse);
      expect(authService.logoutCallCount, 2);
    });
  });

  group('Firebase Error Handling', () {
    final errorCases = <String, String>{
      'invalid-email': 'Please enter a valid email address.',
      'email-already-in-use':
          'An account already exists with this email address.',
      'weak-password': 'Please choose a stronger password.',
      'user-not-found': 'Incorrect email address or password.',
      'wrong-password': 'Incorrect email address or password.',
      'invalid-credential': 'Incorrect email address or password.',
      'invalid-login-credentials': 'Incorrect email address or password.',
      'user-disabled': 'This account has been disabled.',
      'network-request-failed':
          'Please check your internet connection and try again.',
      'too-many-requests': 'Too many attempts. Please try again later.',
      'operation-not-allowed':
          'Email and password authentication is not available.',
      'requires-recent-login': 'Please sign in again to continue.',
    };

    for (final entry in errorCases.entries) {
      test('Handles ${entry.key} error correctly', () async {
        authService.loginError = FirebaseAuthException(code: entry.key);

        final result = await loginUser();

        expect(result, isFalse);
        expect(controller.hasError, isTrue);
        expect(controller.errorMessage, entry.value);
        expect(controller.isAuthenticated, isFalse);
        expect(controller.isLoading, isFalse);
      });
    }
  });

  group('Loading State and Request Prevention', () {
    test('Updates loading state during registration', () async {
      final completer = Completer<void>();

      authService.operationCompleter = completer;

      final registration = registerUser();

      try {
        expect(controller.isLoading, isTrue);
        expect(authService.registerCallCount, 1);
      } finally {
        completer.complete();
        await registration;
      }

      expect(controller.isLoading, isFalse);
      expect(controller.isAuthenticated, isTrue);
    });

    test('Prevents duplicate login requests', () async {
      addTestUser();

      final completer = Completer<void>();

      authService.operationCompleter = completer;

      final firstLogin = loginUser();

      try {
        expect(controller.isLoading, isTrue);

        final secondLogin = await loginUser();

        expect(secondLogin, isFalse);
        expect(authService.loginCallCount, 1);
      } finally {
        completer.complete();
        await firstLogin;
      }

      expect(controller.isLoading, isFalse);
      expect(controller.isAuthenticated, isTrue);
    });

    test('Prevents duplicate registration requests', () async {
      final completer = Completer<void>();

      authService.operationCompleter = completer;

      final firstRegistration = registerUser();

      try {
        expect(controller.isLoading, isTrue);

        final secondRegistration = await registerUser();

        expect(secondRegistration, isFalse);
        expect(authService.registerCallCount, 1);
      } finally {
        completer.complete();
        await firstRegistration;
      }

      expect(controller.isLoading, isFalse);
      expect(controller.isAuthenticated, isTrue);
    });

    test('Prevents duplicate logout requests', () async {
      await authenticateUser();

      final completer = Completer<void>();

      authService.operationCompleter = completer;

      final firstLogout = controller.logout();

      try {
        expect(controller.isLoading, isTrue);

        final secondLogout = await controller.logout();

        expect(secondLogout, isFalse);
        expect(authService.logoutCallCount, 1);
      } finally {
        completer.complete();
        await firstLogout;
      }

      expect(controller.isLoading, isFalse);
      expect(controller.isAuthenticated, isFalse);
    });
  });

  group('Authentication State Changes', () {
    test('Responds to an external authenticated user event', () async {
      int notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      authService.setCurrentUser(
        FakeAuthUser(uid: testUid, email: testEmail, displayName: testName),
      );

      await flushEvents();

      expect(controller.isAuthenticated, isTrue);
      expect(controller.userId, testUid);
      expect(controller.userName, testName);
      expect(notifications, greaterThan(0));
    });

    test('Responds to an external sign-out event', () async {
      await authenticateUser();

      authService.setCurrentUser(null);

      await flushEvents();

      expect(controller.isAuthenticated, isFalse);
      expect(controller.currentUser, isNull);
      expect(controller.userId, isEmpty);
    });

    test('Handles an unexpected authentication stream error', () async {
      authService.emitAuthError(StateError('Unexpected authentication error'));

      await flushEvents();

      expect(controller.isInitializing, isFalse);
      expect(controller.hasError, isTrue);
      expect(
        controller.errorMessage,
        'Something went wrong. Please try again.',
      );
    });
  });

  group('Error Clearing', () {
    test('Clears an existing authentication error', () async {
      await controller.login(email: 'invalid-email', password: testPassword);

      expect(controller.hasError, isTrue);

      controller.clearError();

      expect(controller.hasError, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test('Clears a previous error when a new login succeeds', () async {
      addTestUser();

      await controller.login(email: testEmail, password: 'WrongPassword');

      expect(controller.hasError, isTrue);

      final result = await loginUser();

      expect(result, isTrue);
      expect(controller.hasError, isFalse);
      expect(controller.errorMessage, isNull);
      expect(controller.isAuthenticated, isTrue);
    });
  });

  group('Resource Cleanup', () {
    test('Stops authentication stream notifications after disposal', () async {
      int notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      controller.dispose();
      controllerDisposed = true;

      authService.setCurrentUser(
        FakeAuthUser(uid: testUid, email: testEmail, displayName: testName),
      );

      await flushEvents();

      expect(notifications, 0);
    });

    test('Safely completes a pending login after disposal', () async {
      addTestUser();

      final completer = Completer<void>();

      authService.operationCompleter = completer;

      final pendingLogin = loginUser();

      expect(controller.isLoading, isTrue);

      controller.dispose();
      controllerDisposed = true;

      completer.complete();

      expect(await pendingLogin, isTrue);

      await flushEvents();

      expect(controller.isLoading, isFalse);
    });
  });
}
