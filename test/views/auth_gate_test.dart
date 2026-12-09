import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/auth_controller.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/main.dart';
import 'package:smartstudy/views/screens/auth_gate.dart';
import 'package:smartstudy/views/screens/authenticated_session.dart';
import 'package:smartstudy/views/screens/dashboard_screen.dart';
import 'package:smartstudy/views/screens/login_screen.dart';
import 'package:smartstudy/views/screens/main_navigation_screen.dart';

import '../helpers/fake_auth_service.dart';

void main() {
  late FakeAuthService authService;
  late AuthController authController;

  const testUid = 'auth_gate_user_001';
  const testName = 'Test Student';
  const testEmail = 'student@example.com';
  const testPassword = 'StudyTest@123';

  FakeAuthUser createTestUser() {
    return FakeAuthUser(uid: testUid, email: testEmail, displayName: testName);
  }

  setUp(() {
    authService = FakeAuthService();

    authController = AuthController(authService: authService);
  });

  tearDown(() async {
    authController.dispose();
    await authService.dispose();
  });

  Future<void> pumpAuthGate(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: authController,
        child: MaterialApp(
          title: 'SmartStudy',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: const AuthGate(),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  void addTestUser() {
    authService.addTestUser(
      uid: testUid,
      name: testName,
      email: testEmail,
      password: testPassword,
    );
  }

  Future<bool> loginUser() {
    return authController.login(email: testEmail, password: testPassword);
  }

  Future<bool> registerUser() {
    return authController.register(
      name: testName,
      email: testEmail,
      password: testPassword,
    );
  }

  void expectLoginScreen() {
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(AuthenticatedSession), findsNothing);
    expect(find.byType(MainNavigationScreen), findsNothing);
  }

  void expectDashboardScreen() {
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(AuthenticatedSession), findsOneWidget);
    expect(find.byType(MainNavigationScreen), findsOneWidget);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  }

  group('AuthGate Widget Tests', () {
    testWidgets('Unauthenticated user sees Login screen', (tester) async {
      await pumpAuthGate(tester);

      expectLoginScreen();

      expect(authController.isAuthenticated, isFalse);
      expect(authController.isInitializing, isFalse);
      expect(find.text('Welcome Back!'), findsOneWidget);
    });

    testWidgets('Existing authenticated user sees Dashboard', (tester) async {
      authController.dispose();
      await authService.dispose();

      authService = FakeAuthService(initialUser: createTestUser());

      authController = AuthController(authService: authService);

      await pumpAuthGate(tester);

      expectDashboardScreen();

      expect(authController.isAuthenticated, isTrue);
      expect(authController.userId, testUid);
      expect(find.text('Hello, Test Student!'), findsOneWidget);
    });

    testWidgets('Successful login opens Dashboard', (tester) async {
      addTestUser();

      await pumpAuthGate(tester);

      expectLoginScreen();

      final result = await loginUser();

      await tester.pumpAndSettle();

      expect(result, isTrue);
      expectDashboardScreen();

      expect(authController.userId, testUid);
      expect(find.text('Hello, Test Student!'), findsOneWidget);
    });

    testWidgets('Failed login preserves Login screen', (tester) async {
      addTestUser();

      await pumpAuthGate(tester);

      final result = await authController.login(
        email: testEmail,
        password: 'IncorrectPassword',
      );

      await tester.pumpAndSettle();

      expect(result, isFalse);
      expectLoginScreen();

      expect(authController.isAuthenticated, isFalse);
      expect(
        authController.errorMessage,
        'Incorrect email address or password.',
      );
    });

    testWidgets('Successful registration opens Dashboard', (tester) async {
      await pumpAuthGate(tester);

      expectLoginScreen();

      final result = await registerUser();

      await tester.pumpAndSettle();

      expect(result, isTrue);
      expectDashboardScreen();

      expect(authController.isAuthenticated, isTrue);
      expect(authController.userEmail, testEmail);
      expect(find.text('Hello, Test Student!'), findsOneWidget);
    });

    testWidgets('Failed registration preserves Login screen', (tester) async {
      addTestUser();

      await pumpAuthGate(tester);

      final result = await registerUser();

      await tester.pumpAndSettle();

      expect(result, isFalse);
      expectLoginScreen();

      expect(authController.isAuthenticated, isFalse);
      expect(
        authController.errorMessage,
        'An account already exists with this email address.',
      );
    });

    testWidgets('Successful logout returns to Login screen', (tester) async {
      addTestUser();

      await pumpAuthGate(tester);

      expect(await loginUser(), isTrue);

      await tester.pumpAndSettle();

      expectDashboardScreen();

      final result = await authController.logout();

      await tester.pumpAndSettle();

      expect(result, isTrue);
      expectLoginScreen();

      expect(authController.currentUser, isNull);
      expect(authService.logoutCallCount, 1);
    });

    testWidgets('Failed logout preserves authenticated session', (
      tester,
    ) async {
      addTestUser();

      await pumpAuthGate(tester);

      expect(await loginUser(), isTrue);

      await tester.pumpAndSettle();

      expectDashboardScreen();

      final originalSession = tester.element(find.byType(AuthenticatedSession));

      authService.logoutError = FirebaseAuthException(
        code: 'network-request-failed',
      );

      final result = await authController.logout();

      await tester.pumpAndSettle();

      expect(result, isFalse);
      expectDashboardScreen();

      expect(authController.userId, testUid);
      expect(authController.isAuthenticated, isTrue);

      expect(
        tester.element(find.byType(AuthenticatedSession)),
        same(originalSession),
      );
    });

    testWidgets('External authentication event opens Dashboard', (
      tester,
    ) async {
      await pumpAuthGate(tester);

      expectLoginScreen();

      authService.setCurrentUser(createTestUser());

      await tester.pumpAndSettle();

      expectDashboardScreen();

      expect(authController.userId, testUid);
      expect(find.text('Hello, Test Student!'), findsOneWidget);
    });

    testWidgets('External sign-out returns to Login screen', (tester) async {
      await pumpAuthGate(tester);

      authService.setCurrentUser(createTestUser());

      await tester.pumpAndSettle();

      expectDashboardScreen();

      authService.setCurrentUser(null);

      await tester.pumpAndSettle();

      expectLoginScreen();

      expect(authController.isAuthenticated, isFalse);
    });

    testWidgets('Changing user updates personalized greeting', (tester) async {
      await pumpAuthGate(tester);

      authService.setCurrentUser(createTestUser());

      await tester.pumpAndSettle();

      expect(find.text('Hello, Test Student!'), findsOneWidget);

      authService.setCurrentUser(
        FakeAuthUser(
          uid: 'auth_gate_user_002',
          email: 'second@example.com',
          displayName: 'Second Student',
        ),
      );

      await tester.pumpAndSettle();

      expectDashboardScreen();

      expect(find.text('Hello, Test Student!'), findsNothing);
      expect(find.text('Hello, Second Student!'), findsOneWidget);
      expect(authController.userId, 'auth_gate_user_002');
    });

    testWidgets('Authenticated session uses correct user ID', (tester) async {
      await pumpAuthGate(tester);

      authService.setCurrentUser(createTestUser());

      await tester.pumpAndSettle();

      final session = tester.widget<AuthenticatedSession>(
        find.byType(AuthenticatedSession),
      );

      expect(session.key, const ValueKey(testUid));
    });

    testWidgets('Displays loading state during registration', (tester) async {
      await pumpAuthGate(tester);

      final completer = Completer<void>();

      authService.operationCompleter = completer;

      final registration = registerUser();

      try {
        await tester.pump();

        expect(authController.isLoading, isTrue);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(AuthenticatedSession), findsNothing);
      } finally {
        completer.complete();
        await registration;
      }

      await tester.pumpAndSettle();

      expect(authController.isLoading, isFalse);
      expectDashboardScreen();
    });

    testWidgets('Displays loading state during login', (tester) async {
      addTestUser();

      await pumpAuthGate(tester);

      final completer = Completer<void>();

      authService.operationCompleter = completer;

      final login = loginUser();

      try {
        await tester.pump();

        expect(authController.isLoading, isTrue);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(AuthenticatedSession), findsNothing);
      } finally {
        completer.complete();
        await login;
      }

      await tester.pumpAndSettle();

      expect(authController.isLoading, isFalse);
      expectDashboardScreen();
    });

    testWidgets('Initialization error screen renders correctly', (
      tester,
    ) async {
      await tester.pumpWidget(const InitializationErrorApp());

      await tester.pumpAndSettle();

      expect(find.text('Unable to start SmartStudy'), findsOneWidget);

      expect(
        find.text('Please close the application and try again.'),
        findsOneWidget,
      );

      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);

      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(AuthenticatedSession), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
