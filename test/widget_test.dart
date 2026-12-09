import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/auth_controller.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/views/screens/login_screen.dart';

import 'helpers/fake_auth_service.dart';

void main() {
  late FakeAuthService authService;
  late AuthController authController;

  setUp(() {
    authService = FakeAuthService();

    authController = AuthController(authService: authService);
  });

  tearDown(() async {
    authController.dispose();
    await authService.dispose();
  });

  Future<void> pumpLoginScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: authController,
        child: MaterialApp(
          title: 'SmartStudy',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('Login screen displays correctly', (tester) async {
    await pumpLoginScreen(tester);

    expect(find.text('SmartStudy'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
  });

  testWidgets('Login validates empty fields', (tester) async {
    await pumpLoginScreen(tester);

    final signInButton = find.widgetWithText(ElevatedButton, 'Sign In');

    await tester.ensureVisible(signInButton);
    await tester.tap(signInButton);
    await tester.pumpAndSettle();

    expect(find.text('Please enter your email address.'), findsOneWidget);

    expect(find.text('Please enter your password.'), findsOneWidget);

    expect(authService.loginCallCount, 0);
  });

  testWidgets('Sign Up opens registration screen', (tester) async {
    await pumpLoginScreen(tester);

    final signUpButton = find.widgetWithText(TextButton, 'Sign Up');

    await tester.ensureVisible(signUpButton);
    await tester.tap(signUpButton);
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsNWidgets(2));
    expect(find.byType(TextFormField), findsNWidgets(4));
  });
}
