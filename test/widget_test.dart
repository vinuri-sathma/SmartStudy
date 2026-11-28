import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/main.dart';

void main() {
  testWidgets('Login screen displays correctly', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('SmartStudy'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
  });

  testWidgets('Login validates empty fields', (tester) async {
    await tester.pumpWidget(const MyApp());

    final signInButton = find.widgetWithText(ElevatedButton, 'Sign In');

    await tester.ensureVisible(signInButton);
    await tester.tap(signInButton);
    await tester.pumpAndSettle();

    expect(find.text('Please enter your email address.'), findsOneWidget);

    expect(find.text('Please enter your password.'), findsOneWidget);
  });

  testWidgets('Sign Up opens registration screen', (tester) async {
    await tester.pumpWidget(const MyApp());

    final signUpButton = find.widgetWithText(TextButton, 'Sign Up');

    await tester.ensureVisible(signUpButton);
    await tester.tap(signUpButton);
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsNWidgets(2));
    expect(find.byType(TextFormField), findsNWidgets(4));
  });
}
