import 'dart:async';

import 'package:clock/clock.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/auth_controller.dart';
import 'package:smartstudy/controllers/smart_planner_controller.dart';
import 'package:smartstudy/controllers/study_preferences_controller.dart';
import 'package:smartstudy/controllers/study_session_controller.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/models/subject.dart';
import 'package:smartstudy/views/screens/auth_gate.dart';
import 'package:smartstudy/views/screens/authenticated_session.dart';
import 'package:smartstudy/views/screens/login_screen.dart';
import 'package:smartstudy/views/screens/main_navigation_screen.dart';

import '../helpers/fake_auth_service.dart';

final testNow = DateTime(2026, 12, 9, 8);

class SessionTestData {
  final SubjectController subjects;
  final AcademicTaskController tasks;
  final StudySessionController sessions;
  final StudyPreferencesController preferences;
  final SmartPlannerController planner;

  SessionTestData(BuildContext context)
    : subjects = context.read<SubjectController>(),
      tasks = context.read<AcademicTaskController>(),
      sessions = context.read<StudySessionController>(),
      preferences = context.read<StudyPreferencesController>(),
      planner = context.read<SmartPlannerController>();

  void addAcademicData() {
    expect(
      subjects.addSubject(
        name: 'Mobile Application Development',
        difficulty: SubjectDifficulty.medium,
        colorValue: 0xFF6C63FF,
      ),
      isTrue,
    );

    expect(
      tasks.addTask(
        title: 'Mobile App Assignment',
        subjectId: subjects.subjects.first.id,
        type: TaskType.assignment,
        description: 'User isolation test task',
        deadline: testNow.add(const Duration(days: 3)),
        estimatedDuration: 120,
        importance: TaskImportance.high,
        difficulty: TaskDifficulty.medium,
      ),
      isTrue,
    );

    expect(
      sessions.addSession(
        taskId: tasks.tasks.first.id,
        studyDate: DateTime(2026, 12, 9),
        startTime: DateTime(2026, 12, 9, 10),
        endTime: DateTime(2026, 12, 9, 11),
        notes: 'User isolation test session',
      ),
      isTrue,
    );

    preferences.setDayAvailability(DateTime.wednesday, true);

    expect(
      preferences.addTimeSlot(
        weekday: DateTime.wednesday,
        startMinutes: 540,
        endMinutes: 720,
      ),
      isTrue,
    );

    preferences.savePreferences();
  }

  void expectEmpty() {
    expect(subjects.subjects, isEmpty);
    expect(tasks.tasks, isEmpty);
    expect(sessions.sessions, isEmpty);
    expect(preferences.availableDays, isEmpty);
    expect(preferences.timeSlots, isEmpty);
    expect(preferences.savedPreferences.availableDays, isEmpty);
    expect(preferences.savedPreferences.timeSlots, isEmpty);
    expect(preferences.hasUnsavedChanges, isFalse);
    expect(planner.hasGeneratedPlan, isFalse);
  }

  void expectAcademicData() {
    expect(subjects.totalSubjects, 1);
    expect(tasks.totalTasks, 1);
    expect(sessions.totalSessions, 1);
    expect(preferences.totalAvailableDays, 1);
    expect(preferences.timeSlots.length, 1);
    expect(preferences.totalWeeklyStudyMinutes, 180);
    expect(preferences.savedPreferences.totalWeeklyStudyMinutes, 180);
  }

  void expectDifferentControllers(SessionTestData previous) {
    expect(subjects, isNot(same(previous.subjects)));
    expect(tasks, isNot(same(previous.tasks)));
    expect(sessions, isNot(same(previous.sessions)));
    expect(preferences, isNot(same(previous.preferences)));
    expect(planner, isNot(same(previous.planner)));
  }

  void expectSameControllers(SessionTestData previous) {
    expect(subjects, same(previous.subjects));
    expect(tasks, same(previous.tasks));
    expect(sessions, same(previous.sessions));
    expect(preferences, same(previous.preferences));
    expect(planner, same(previous.planner));
  }
}

void main() {
  late FakeAuthService authService;
  late AuthController authController;

  const firstUid = 'isolation_user_001';
  const secondUid = 'isolation_user_002';

  const firstEmail = 'first@example.com';
  const secondEmail = 'second@example.com';

  const password = 'StudyTest@123';

  setUp(() {
    authService = FakeAuthService();

    authService.addTestUser(
      uid: firstUid,
      name: 'First Student',
      email: firstEmail,
      password: password,
    );

    authService.addTestUser(
      uid: secondUid,
      name: 'Second Student',
      email: secondEmail,
      password: password,
    );

    authController = AuthController(authService: authService);
  });

  tearDown(() async {
    authController.dispose();
    await authService.dispose();
  });

  Future<void> pumpApplication(WidgetTester tester) async {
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

  Future<void> login(WidgetTester tester, String email) async {
    expect(
      await authController.login(email: email, password: password),
      isTrue,
    );

    await tester.pumpAndSettle();

    expect(find.byType(AuthenticatedSession), findsOneWidget);
    expect(find.byType(MainNavigationScreen), findsOneWidget);
  }

  Future<void> logout(WidgetTester tester) async {
    expect(await authController.logout(), isTrue);

    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(AuthenticatedSession), findsNothing);
  }

  SessionTestData getSessionData(WidgetTester tester) {
    final context = tester.element(find.byType(MainNavigationScreen));

    return SessionTestData(context);
  }

  Future<SessionTestData> createFirstSession(WidgetTester tester) async {
    await pumpApplication(tester);
    await login(tester, firstEmail);

    final data = getSessionData(tester);

    data.addAcademicData();

    await tester.pumpAndSettle();

    data.expectAcademicData();

    return data;
  }

  void sessionTest(
    String name,
    Future<void> Function(WidgetTester tester) body,
  ) {
    testWidgets(name, (tester) async {
      await withClock(Clock.fixed(testNow), () async {
        try {
          await body(tester);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
      });
    });
  }

  group('Authenticated Session Isolation Tests', () {
    sessionTest('New authenticated session starts without sample data', (
      tester,
    ) async {
      await pumpApplication(tester);
      await login(tester, firstEmail);

      final data = getSessionData(tester);

      data.expectEmpty();

      expect(authController.userId, firstUid);
      expect(find.text('Hello, First Student!'), findsOneWidget);
    });

    sessionTest('Authenticated session provides all academic controllers', (
      tester,
    ) async {
      await pumpApplication(tester);
      await login(tester, firstEmail);

      final data = getSessionData(tester);

      expect(data.subjects, isA<SubjectController>());
      expect(data.tasks, isA<AcademicTaskController>());
      expect(data.sessions, isA<StudySessionController>());
      expect(data.preferences, isA<StudyPreferencesController>());
      expect(data.planner, isA<SmartPlannerController>());
    });

    sessionTest('Academic data remains available within the same session', (
      tester,
    ) async {
      final data = await createFirstSession(tester);

      await tester.pumpAndSettle();

      final currentData = getSessionData(tester);

      currentData.expectSameControllers(data);
      currentData.expectAcademicData();
    });

    sessionTest('Logout removes the authenticated session', (tester) async {
      await createFirstSession(tester);

      await logout(tester);

      expect(authController.isAuthenticated, isFalse);
      expect(find.byType(MainNavigationScreen), findsNothing);
      expect(find.text('Hello, First Student!'), findsNothing);
    });

    sessionTest('Second account cannot access first account subjects', (
      tester,
    ) async {
      await createFirstSession(tester);

      await logout(tester);
      await login(tester, secondEmail);

      final secondData = getSessionData(tester);

      expect(authController.userId, secondUid);
      expect(secondData.subjects.subjects, isEmpty);
    });

    sessionTest('Second account cannot access first account tasks', (
      tester,
    ) async {
      await createFirstSession(tester);

      await logout(tester);
      await login(tester, secondEmail);

      final secondData = getSessionData(tester);

      expect(secondData.tasks.tasks, isEmpty);
    });

    sessionTest('Second account cannot access first account study sessions', (
      tester,
    ) async {
      await createFirstSession(tester);

      await logout(tester);
      await login(tester, secondEmail);

      final secondData = getSessionData(tester);

      expect(secondData.sessions.sessions, isEmpty);
    });

    sessionTest(
      'Second account cannot access first account study preferences',
      (tester) async {
        await createFirstSession(tester);

        await logout(tester);
        await login(tester, secondEmail);

        final secondData = getSessionData(tester);

        expect(secondData.preferences.availableDays, isEmpty);
        expect(secondData.preferences.timeSlots, isEmpty);

        expect(secondData.preferences.savedPreferences.timeSlots, isEmpty);

        expect(secondData.preferences.totalWeeklyStudyMinutes, 0);
      },
    );

    sessionTest('Switching accounts creates new academic controllers', (
      tester,
    ) async {
      final firstData = await createFirstSession(tester);

      await logout(tester);
      await login(tester, secondEmail);

      final secondData = getSessionData(tester);

      secondData.expectDifferentControllers(firstData);
      secondData.expectEmpty();

      expect(find.text('Hello, Second Student!'), findsOneWidget);
      expect(find.text('Hello, First Student!'), findsNothing);
    });

    sessionTest(
      'Returning to first account creates a fresh in-memory session',
      (tester) async {
        final firstData = await createFirstSession(tester);

        await logout(tester);
        await login(tester, secondEmail);

        final secondData = getSessionData(tester);

        secondData.addAcademicData();

        await tester.pumpAndSettle();

        await logout(tester);
        await login(tester, firstEmail);

        final restoredData = getSessionData(tester);

        restoredData.expectDifferentControllers(firstData);
        restoredData.expectDifferentControllers(secondData);
        restoredData.expectEmpty();

        expect(authController.userId, firstUid);
      },
    );

    sessionTest('Failed logout preserves existing academic data', (
      tester,
    ) async {
      final originalData = await createFirstSession(tester);

      authService.logoutError = FirebaseAuthException(
        code: 'network-request-failed',
      );

      expect(await authController.logout(), isFalse);

      await tester.pumpAndSettle();

      final currentData = getSessionData(tester);

      currentData.expectSameControllers(originalData);
      currentData.expectAcademicData();

      expect(authController.isAuthenticated, isTrue);
      expect(authController.userId, firstUid);
    });

    sessionTest('Pending logout preserves session until completion', (
      tester,
    ) async {
      final originalData = await createFirstSession(tester);

      final completer = Completer<void>();

      authService.operationCompleter = completer;

      final pendingLogout = authController.logout();

      try {
        await tester.pump();

        expect(authController.isLoading, isTrue);

        final currentData = getSessionData(tester);

        currentData.expectSameControllers(originalData);
        currentData.expectAcademicData();
      } finally {
        completer.complete();
        await pendingLogout;
      }

      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(AuthenticatedSession), findsNothing);
      expect(authController.isAuthenticated, isFalse);
    });

    sessionTest('Profile updates for same user preserve academic controllers', (
      tester,
    ) async {
      final originalData = await createFirstSession(tester);

      authService.setCurrentUser(
        FakeAuthUser(
          uid: firstUid,
          email: firstEmail,
          displayName: 'Updated Student',
        ),
      );

      await tester.pumpAndSettle();

      final currentData = getSessionData(tester);

      currentData.expectSameControllers(originalData);
      currentData.expectAcademicData();

      expect(find.text('Hello, Updated Student!'), findsOneWidget);
      expect(authController.userId, firstUid);
    });

    sessionTest('External account change replaces the academic session', (
      tester,
    ) async {
      final firstData = await createFirstSession(tester);

      authService.setCurrentUser(
        FakeAuthUser(
          uid: secondUid,
          email: secondEmail,
          displayName: 'Second Student',
        ),
      );

      await tester.pumpAndSettle();

      final secondData = getSessionData(tester);

      secondData.expectDifferentControllers(firstData);
      secondData.expectEmpty();

      expect(authController.userId, secondUid);
      expect(find.text('Hello, Second Student!'), findsOneWidget);
    });

    sessionTest('External sign-out clears the authenticated session', (
      tester,
    ) async {
      await createFirstSession(tester);

      authService.setCurrentUser(null);

      await tester.pumpAndSettle();

      expect(authController.isAuthenticated, isFalse);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(AuthenticatedSession), findsNothing);
      expect(find.byType(MainNavigationScreen), findsNothing);
    });
  });
}
