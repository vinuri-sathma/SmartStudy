import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/auth_controller.dart';
import 'package:smartstudy/controllers/study_preferences_controller.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/views/screens/settings_screen.dart';

import '../helpers/fake_auth_service.dart';

void main() {
  late StudyPreferencesController controller;
  late FakeAuthService authService;
  late AuthController authController;

  setUp(() {
    controller = StudyPreferencesController();

    authService = FakeAuthService(
      initialUser: FakeAuthUser(
        uid: 'settings_test_user',
        email: 'student@example.com',
        displayName: 'Test Student',
      ),
    );

    authController = AuthController(authService: authService);
  });

  tearDown(() async {
    controller.dispose();
    authController.dispose();

    await authService.dispose();
  });

  Future<void> pumpSettingsScreen(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1600));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<StudyPreferencesController>.value(
            value: controller,
          ),
          ChangeNotifierProvider<AuthController>.value(value: authController),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SettingsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  void addMondaySlot() {
    controller.setDayAvailability(DateTime.monday, true);

    controller.addTimeSlot(
      weekday: DateTime.monday,
      startMinutes: 540,
      endMinutes: 660,
    );
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder dialogAction(String label) {
    return find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(label),
    );
  }

  group('Settings Screen Widget Tests', () {
    testWidgets('TC635 - Displays Settings screen title', (tester) async {
      await pumpSettingsScreen(tester);

      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('TC636 - Displays authenticated student profile', (
      tester,
    ) async {
      await pumpSettingsScreen(tester);

      expect(find.text('Test Student'), findsOneWidget);
      expect(find.text('student@example.com'), findsOneWidget);
    });

    testWidgets('TC637 - Displays study preferences section', (tester) async {
      await pumpSettingsScreen(tester);

      expect(find.text('Study Preferences'), findsOneWidget);
    });

    testWidgets('TC638 - Displays available days summary', (tester) async {
      await pumpSettingsScreen(tester);

      expect(find.text('Available Days'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('TC639 - Displays weekly study time summary', (tester) async {
      await pumpSettingsScreen(tester);

      expect(find.text('Weekly Study Time'), findsOneWidget);
      expect(find.text('0 min'), findsOneWidget);
    });

    testWidgets('TC640 - Displays all seven weekday chips', (tester) async {
      await pumpSettingsScreen(tester);

      expect(find.byType(FilterChip), findsNWidgets(7));

      for (final day in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']) {
        expect(find.text(day), findsOneWidget);
      }
    });

    testWidgets('TC641 - Displays empty time slot message', (tester) async {
      await pumpSettingsScreen(tester);

      expect(find.text('No time slots configured'), findsOneWidget);
    });

    testWidgets('TC642 - Disables add slot without available days', (
      tester,
    ) async {
      await pumpSettingsScreen(tester);

      final button = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (widget) => widget is IconButton && widget.tooltip == 'Add time slot',
        ),
      );

      expect(button.onPressed, isNull);
    });

    testWidgets('TC643 - Enables day through weekday chip', (tester) async {
      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Mon'));

      expect(controller.isDayAvailable(DateTime.monday), isTrue);
      expect(controller.totalAvailableDays, 1);
    });

    testWidgets('TC644 - Disables selected day through weekday chip', (
      tester,
    ) async {
      controller.setDayAvailability(DateTime.monday, true);

      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Mon'));

      expect(controller.isDayAvailable(DateTime.monday), isFalse);
    });

    testWidgets('TC645 - Enables add slot after selecting a day', (
      tester,
    ) async {
      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Mon'));

      final button = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (widget) => widget is IconButton && widget.tooltip == 'Add time slot',
        ),
      );

      expect(button.onPressed, isNotNull);
    });

    testWidgets('TC646 - Opens add time slot popup', (tester) async {
      controller.setDayAvailability(DateTime.monday, true);

      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.byTooltip('Add time slot'));

      expect(find.text('Add Time Slot'), findsWidgets);
      expect(find.byType(Form), findsOneWidget);
    });

    testWidgets('TC647 - Cancels add time slot popup', (tester) async {
      controller.setDayAvailability(DateTime.monday, true);

      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.byTooltip('Add time slot'));

      await tapVisible(tester, find.text('Cancel'));

      expect(controller.timeSlots, isEmpty);
      expect(find.byType(Form), findsNothing);
    });

    testWidgets('TC648 - Displays existing active time slot', (tester) async {
      addMondaySlot();

      await pumpSettingsScreen(tester);

      expect(find.text('Monday'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);

      expect(
        find.byKey(ValueKey(controller.timeSlots.first.id)),
        findsOneWidget,
      );
    });

    testWidgets('TC649 - Displays inactive time slot', (tester) async {
      addMondaySlot();

      controller.setDayAvailability(DateTime.monday, false);

      await pumpSettingsScreen(tester);

      expect(find.text('Monday'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
      expect(controller.timeSlots.length, 1);
    });

    testWidgets('TC650 - Displays unsaved changes warning', (tester) async {
      controller.setDayAvailability(DateTime.monday, true);

      await pumpSettingsScreen(tester);

      expect(find.text('You have unsaved changes.'), findsOneWidget);
    });

    testWidgets('TC651 - Hides warning when no changes exist', (tester) async {
      await pumpSettingsScreen(tester);

      expect(find.text('You have unsaved changes.'), findsNothing);
    });

    testWidgets('TC652 - Saves preferences through save button', (
      tester,
    ) async {
      addMondaySlot();

      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Save Preferences'));

      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.savedPreferences.totalWeeklyStudyMinutes, 120);
    });

    testWidgets('TC653 - Opens discard confirmation dialog', (tester) async {
      addMondaySlot();

      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Discard Changes'));

      expect(find.text('Discard Changes?'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('TC654 - Cancels discard confirmation', (tester) async {
      addMondaySlot();

      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Discard Changes'));

      await tapVisible(tester, find.text('Cancel'));

      expect(controller.hasUnsavedChanges, isTrue);
      expect(controller.timeSlots.length, 1);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('TC655 - Discards unsaved preferences', (tester) async {
      addMondaySlot();

      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Discard Changes'));

      await tapVisible(tester, find.text('Discard'));

      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.availableDays, isEmpty);
      expect(controller.timeSlots, isEmpty);
    });

    testWidgets('TC656 - Restores previously saved preferences', (
      tester,
    ) async {
      addMondaySlot();
      controller.savePreferences();

      controller.setDayAvailability(DateTime.wednesday, true);

      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Discard Changes'));

      await tapVisible(tester, find.text('Discard'));

      expect(controller.availableDays, [DateTime.monday]);
      expect(controller.timeSlots.length, 1);
      expect(controller.totalWeeklyStudyMinutes, 120);
    });

    testWidgets('TC657 - Displays backend synchronization status', (
      tester,
    ) async {
      await pumpSettingsScreen(tester);

      expect(find.text('Data synchronization not connected'), findsOneWidget);
    });

    testWidgets('TC658 - Displays logout button', (tester) async {
      await pumpSettingsScreen(tester);

      expect(find.text('Logout'), findsOneWidget);
      expect(authController.isAuthenticated, isTrue);
    });

    testWidgets('TC659 - Displays logout confirmation dialog', (tester) async {
      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Logout'));

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(dialogAction('Cancel'), findsOneWidget);
      expect(dialogAction('Logout'), findsOneWidget);

      expect(authController.isAuthenticated, isTrue);
      expect(authService.logoutCallCount, 0);
    });

    testWidgets('TC660 - Renders settings without framework errors', (
      tester,
    ) async {
      addMondaySlot();

      await pumpSettingsScreen(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Cancelling logout preserves authenticated session', (
      tester,
    ) async {
      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Logout'));

      await tapVisible(tester, dialogAction('Cancel'));

      expect(find.byType(AlertDialog), findsNothing);
      expect(authController.isAuthenticated, isTrue);
      expect(authController.userId, 'settings_test_user');
      expect(authService.logoutCallCount, 0);
    });

    testWidgets('Confirming logout signs out authenticated user', (
      tester,
    ) async {
      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Logout'));

      await tapVisible(tester, dialogAction('Logout'));

      expect(authService.logoutCallCount, 1);
      expect(authController.isAuthenticated, isFalse);
      expect(authController.currentUser, isNull);
      expect(authService.currentUser, isNull);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Logout warns about unsaved study preferences', (tester) async {
      addMondaySlot();

      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Logout'));

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(dialogAction('Discard and Logout'), findsOneWidget);

      expect(controller.hasUnsavedChanges, isTrue);
      expect(authService.logoutCallCount, 0);
    });

    testWidgets('Cancelling logout preserves unsaved preferences', (
      tester,
    ) async {
      addMondaySlot();

      await pumpSettingsScreen(tester);

      await tapVisible(tester, find.text('Logout'));

      await tapVisible(tester, dialogAction('Cancel'));

      expect(authController.isAuthenticated, isTrue);
      expect(controller.hasUnsavedChanges, isTrue);
      expect(controller.timeSlots.length, 1);
      expect(controller.totalWeeklyStudyMinutes, 120);
      expect(authService.logoutCallCount, 0);
    });
  });
}
