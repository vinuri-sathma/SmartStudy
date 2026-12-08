import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/study_session_controller.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/views/dialogs/study_session_details_sheet.dart';
import 'package:smartstudy/views/dialogs/study_session_form_sheet.dart';
import 'package:smartstudy/views/screens/study_schedule_screen.dart';
import 'package:smartstudy/views/widgets/study_session_card.dart';

void main() {
  late AcademicTaskController taskController;
  late SubjectController subjectController;
  late StudySessionController sessionController;

  final now = DateTime(2026, 12, 8, 8);
  final studyDate = DateTime(2026, 12, 9);
  final today = DateTime(2026, 12, 8);
  final nextDate = DateTime(2026, 12, 10);

  setUp(() {
    withClock(Clock.fixed(now), () {
      taskController = AcademicTaskController();
      subjectController = SubjectController();
      sessionController = StudySessionController(taskController);
    });
  });

  tearDown(() {
    sessionController.dispose();
    taskController.dispose();
    subjectController.dispose();
  });

  void fixedWidgetTest(
    String name,
    Future<void> Function(WidgetTester tester) body,
  ) {
    testWidgets(name, (tester) async {
      await withClock(Clock.fixed(now), () => body(tester));
    });
  }

  void addSampleTasks() {
    final subjects = subjectController.subjects;

    expect(
      taskController.addTask(
        title: 'Flutter Assignment',
        subjectId: subjects[0].id,
        type: TaskType.assignment,
        description: 'Complete Flutter assignment',
        deadline: DateTime(2026, 12, 14, 23, 59),
        estimatedDuration: 180,
        importance: TaskImportance.high,
        difficulty: TaskDifficulty.hard,
      ),
      isTrue,
    );

    expect(
      taskController.addTask(
        title: 'Database Revision',
        subjectId: subjects[1].id,
        type: TaskType.revision,
        description: 'Revise database concepts',
        deadline: DateTime(2026, 12, 13, 23, 59),
        estimatedDuration: 120,
        importance: TaskImportance.medium,
        difficulty: TaskDifficulty.medium,
      ),
      isTrue,
    );
  }

  void addSampleSessions() {
    expect(
      sessionController.addSession(
        taskId: taskController.tasks[0].id,
        studyDate: studyDate,
        startTime: DateTime(2026, 12, 9, 9),
        endTime: DateTime(2026, 12, 9, 10, 30),
        notes: 'Complete Flutter UI implementation.',
      ),
      isTrue,
    );

    expect(
      sessionController.addSession(
        taskId: taskController.tasks[1].id,
        studyDate: studyDate,
        startTime: DateTime(2026, 12, 9, 10, 30),
        endTime: DateTime(2026, 12, 9, 11, 30),
        notes: '',
      ),
      isTrue,
    );
  }

  Future<void> loadScreen(
    WidgetTester tester, {
    bool loadTasks = true,
    bool loadSessions = true,
    bool completeFirstSession = false,
    bool completeLastTask = false,
    DateTime? selectedDate,
  }) async {
    await tester.binding.setSurfaceSize(const Size(430, 1200));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    if (loadTasks) {
      addSampleTasks();
    }

    if (loadSessions) {
      addSampleSessions();
    }

    if (completeFirstSession) {
      expect(
        sessionController.toggleSessionCompletion(
          sessionController.sessions.first.id,
        ),
        isTrue,
      );
    }

    if (completeLastTask) {
      expect(
        taskController.toggleTaskCompletion(taskController.tasks.last.id),
        isTrue,
      );
    }

    sessionController.setSelectedDate(selectedDate ?? studyDate);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: taskController),
          ChangeNotifierProvider.value(value: subjectController),
          ChangeNotifierProvider.value(value: sessionController),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const StudyScheduleScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Finder sessionCard(String title) {
    return find.ancestor(
      of: find.text(title),
      matching: find.byType(StudySessionCard),
    );
  }

  Finder cardText(String title, String text) {
    return find.descendant(of: sessionCard(title), matching: find.text(text));
  }

  Finder summaryCount(String label, int count) {
    final summaryLabel = find.text(label).first;

    final summaryColumn = find.ancestor(
      of: summaryLabel,
      matching: find.byType(Column),
    );

    return find.descendant(
      of: summaryColumn.first,
      matching: find.text('$count'),
    );
  }

  Future<void> scrollToSession(WidgetTester tester, String title) async {
    await tester.scrollUntilVisible(
      sessionCard(title),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapSessionAction(
    WidgetTester tester,
    String title,
    String tooltip,
  ) async {
    await scrollToSession(tester, title);

    final action = find.descendant(
      of: sessionCard(title),
      matching: find.byTooltip(tooltip),
    );

    await tapVisible(tester, action);
  }

  Future<void> openAddSession(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Add Session'));
    await tester.pumpAndSettle();
  }

  group('Study Schedule Screen Widget Tests', () {
    fixedWidgetTest('TC383 - Display Study Schedule screen', (tester) async {
      await loadScreen(tester);

      expect(find.text('Study Schedule'), findsOneWidget);

      expect(find.text('Plan and manage your study sessions.'), findsOneWidget);

      expect(find.text('Total Sessions'), findsOneWidget);

      expect(find.text('Scheduled Sessions'), findsOneWidget);

      expect(find.byTooltip('Add Session'), findsOneWidget);
    });

    fixedWidgetTest('TC384 - Display initial summary counts', (tester) async {
      await loadScreen(tester, loadSessions: false);

      expect(summaryCount('Total Sessions', 0), findsOneWidget);

      expect(summaryCount('Pending', 0), findsOneWidget);

      expect(summaryCount('Completed', 0), findsOneWidget);

      expect(find.text('0 sessions'), findsOneWidget);
    });

    fixedWidgetTest('TC385 - Display date selector', (tester) async {
      await loadScreen(tester);

      expect(find.text('09 December 2026'), findsOneWidget);

      expect(find.text(DateFormat('EEEE').format(studyDate)), findsOneWidget);

      expect(find.byTooltip('Previous date'), findsOneWidget);

      expect(find.byTooltip('Next date'), findsOneWidget);

      expect(find.text('Select Date'), findsOneWidget);

      expect(find.text('Today'), findsOneWidget);
    });

    fixedWidgetTest('TC386 - Display empty study schedule state', (
      tester,
    ) async {
      await loadScreen(tester, loadTasks: false, loadSessions: false);

      expect(find.text('No Study Sessions'), findsOneWidget);

      expect(
        find.text('You have no study sessions scheduled for this date.'),
        findsOneWidget,
      );

      expect(find.byType(StudySessionCard), findsNothing);

      expect(find.text('0 sessions'), findsOneWidget);
    });

    fixedWidgetTest('TC387 - Display scheduled session cards', (tester) async {
      await loadScreen(tester);

      expect(sessionCard('Flutter Assignment'), findsOneWidget);

      await scrollToSession(tester, 'Database Revision');

      expect(sessionCard('Database Revision'), findsOneWidget);

      expect(sessionController.totalSessions, 2);
    });

    fixedWidgetTest('TC388 - Display session task and subject', (tester) async {
      await loadScreen(tester);

      expect(
        cardText('Flutter Assignment', 'Flutter Assignment'),
        findsOneWidget,
      );

      expect(
        cardText('Flutter Assignment', 'Mobile Application Development'),
        findsOneWidget,
      );

      await scrollToSession(tester, 'Database Revision');

      expect(
        cardText('Database Revision', 'Database Management'),
        findsOneWidget,
      );
    });

    fixedWidgetTest('TC389 - Display session time and duration', (
      tester,
    ) async {
      await loadScreen(tester);

      expect(
        cardText('Flutter Assignment', '09:00 AM - 10:30 AM'),
        findsOneWidget,
      );

      expect(cardText('Flutter Assignment', '1 hr 30 min'), findsOneWidget);

      await scrollToSession(tester, 'Database Revision');

      expect(
        cardText('Database Revision', '10:30 AM - 11:30 AM'),
        findsOneWidget,
      );

      expect(cardText('Database Revision', '1 hr'), findsOneWidget);
    });

    fixedWidgetTest('TC390 - Display updated summary counts', (tester) async {
      await loadScreen(tester, completeFirstSession: true);

      expect(summaryCount('Total Sessions', 2), findsOneWidget);

      expect(summaryCount('Pending', 1), findsOneWidget);

      expect(summaryCount('Completed', 1), findsOneWidget);

      expect(cardText('Flutter Assignment', 'Completed'), findsOneWidget);

      expect(sessionController.totalSessions, 2);
      expect(sessionController.pendingSessions, 1);
      expect(sessionController.completedSessions, 1);
    });

    fixedWidgetTest('TC391 - Display total study duration', (tester) async {
      await loadScreen(tester);

      expect(find.text('Total Study Duration'), findsOneWidget);

      expect(find.text('2 hr 30 min'), findsOneWidget);

      expect(find.text('0/2 completed'), findsOneWidget);

      expect(sessionController.selectedDateTotalDuration, 150);
    });

    fixedWidgetTest('TC392 - Navigate to previous date', (tester) async {
      await loadScreen(tester);

      await tester.tap(find.byTooltip('Previous date'));

      await tester.pumpAndSettle();

      expect(sessionController.selectedDate, today);

      expect(find.text('08 December 2026'), findsOneWidget);

      expect(find.text("Today's Sessions"), findsOneWidget);

      expect(find.text('No Study Sessions'), findsOneWidget);

      expect(sessionController.totalSessions, 2);
    });

    fixedWidgetTest('TC393 - Navigate to next date', (tester) async {
      await loadScreen(tester);

      await tester.tap(find.byTooltip('Next date'));

      await tester.pumpAndSettle();

      expect(sessionController.selectedDate, nextDate);

      expect(find.text('10 December 2026'), findsOneWidget);

      expect(find.text('No Study Sessions'), findsOneWidget);

      expect(find.text('0 min'), findsOneWidget);

      expect(sessionController.totalSessions, 2);
    });

    fixedWidgetTest('TC394 - Return to current date using Today button', (
      tester,
    ) async {
      await loadScreen(tester, selectedDate: nextDate);

      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();

      expect(sessionController.selectedDate, today);

      expect(find.text('08 December 2026'), findsOneWidget);

      expect(find.text("Today's Sessions"), findsOneWidget);

      final todayButton = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Today'),
      );

      expect(todayButton.onPressed, isNull);
    });

    fixedWidgetTest('TC395 - Open Add Session popup', (tester) async {
      await loadScreen(tester, loadSessions: false);

      await openAddSession(tester);

      expect(find.byType(StudySessionFormSheet), findsOneWidget);

      expect(find.text('Add Study Session'), findsOneWidget);

      final form = tester.widget<StudySessionFormSheet>(
        find.byType(StudySessionFormSheet),
      );

      expect(form.session, isNull);
      expect(form.selectedDate, studyDate);

      expect(find.text('Academic Task *'), findsOneWidget);
    });

    fixedWidgetTest('TC396 - Display pending tasks in session form', (
      tester,
    ) async {
      await loadScreen(tester, loadSessions: false, completeLastTask: true);

      await openAddSession(tester);

      final dropdown = find.byType(DropdownButtonFormField<String>);

      expect(dropdown, findsOneWidget);

      await tapVisible(tester, dropdown);

      expect(find.text('Flutter Assignment'), findsWidgets);

      expect(find.text('Database Revision'), findsNothing);

      await tester.tap(find.text('Flutter Assignment').last);

      await tester.pumpAndSettle();

      expect(
        find.text('Subject: Mobile Application Development'),
        findsOneWidget,
      );
    });

    fixedWidgetTest('TC397 - Open session details by tapping card', (
      tester,
    ) async {
      await loadScreen(tester);

      await scrollToSession(tester, 'Flutter Assignment');

      await tapVisible(
        tester,
        cardText('Flutter Assignment', 'Flutter Assignment'),
      );

      expect(find.byType(StudySessionDetailsSheet), findsOneWidget);

      expect(find.text('Study Session Details'), findsOneWidget);

      final details = tester.widget<StudySessionDetailsSheet>(
        find.byType(StudySessionDetailsSheet),
      );

      expect(details.taskTitle, 'Flutter Assignment');

      expect(details.subjectName, 'Mobile Application Development');

      expect(details.session.id, sessionController.sessions.first.id);

      expect(details.session.durationInMinutes, 90);

      expect(details.session.notes, 'Complete Flutter UI implementation.');
    });

    fixedWidgetTest('TC398 - Open Edit Session popup', (tester) async {
      await loadScreen(tester);

      await tapSessionAction(tester, 'Flutter Assignment', 'Edit session');

      expect(find.byType(StudySessionFormSheet), findsOneWidget);

      expect(find.text('Edit Study Session'), findsOneWidget);

      final form = tester.widget<StudySessionFormSheet>(
        find.byType(StudySessionFormSheet),
      );

      expect(form.session, isNotNull);

      expect(form.session!.id, sessionController.sessions.first.id);

      expect(form.session!.taskId, taskController.tasks.first.id);

      final notesField = tester.widget<TextField>(
        find.descendant(
          of: find.byType(StudySessionFormSheet),
          matching: find.byType(TextField),
        ),
      );

      expect(
        notesField.controller?.text,
        'Complete Flutter UI implementation.',
      );

      expect(find.text('Save Changes'), findsOneWidget);
    });

    fixedWidgetTest('TC399 - Mark session as completed', (tester) async {
      await loadScreen(tester);

      final id = sessionController.sessions.first.id;

      await scrollToSession(tester, 'Flutter Assignment');

      await tapVisible(tester, cardText('Flutter Assignment', 'Mark Complete'));

      expect(sessionController.getSessionById(id)!.isCompleted, isTrue);

      expect(sessionController.completedSessions, 1);
      expect(sessionController.pendingSessions, 1);

      expect(cardText('Flutter Assignment', 'Completed'), findsOneWidget);

      expect(cardText('Flutter Assignment', 'Mark Pending'), findsOneWidget);

      expect(taskController.tasks.first.isCompleted, isFalse);

      expect(find.text('Session marked as completed.'), findsOneWidget);
    });

    fixedWidgetTest('TC400 - Mark completed session as pending', (
      tester,
    ) async {
      await loadScreen(tester, completeFirstSession: true);

      final id = sessionController.sessions.first.id;

      await scrollToSession(tester, 'Flutter Assignment');

      await tapVisible(tester, cardText('Flutter Assignment', 'Mark Pending'));

      expect(sessionController.getSessionById(id)!.isCompleted, isFalse);

      expect(sessionController.completedSessions, 0);
      expect(sessionController.pendingSessions, 2);

      expect(cardText('Flutter Assignment', 'Pending'), findsOneWidget);

      expect(cardText('Flutter Assignment', 'Mark Complete'), findsOneWidget);

      expect(find.text('Session marked as pending.'), findsOneWidget);
    });

    fixedWidgetTest('TC401 - Cancel session deletion', (tester) async {
      await loadScreen(tester);

      final id = sessionController.sessions.first.id;

      await tapSessionAction(tester, 'Flutter Assignment', 'Delete session');

      expect(find.byType(AlertDialog), findsOneWidget);

      expect(find.text('Delete Study Session?'), findsOneWidget);

      expect(
        find.text(
          'Are you sure you want to delete this study session? '
          'This action cannot be undone.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Study Session?'), findsNothing);

      expect(sessionController.getSessionById(id), isNotNull);

      expect(sessionController.totalSessions, 2);

      expect(sessionCard('Flutter Assignment'), findsOneWidget);
    });

    fixedWidgetTest('TC402 - Confirm session deletion', (tester) async {
      await loadScreen(tester);

      final id = sessionController.sessions.first.id;

      await tapSessionAction(tester, 'Flutter Assignment', 'Delete session');

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Study Session?'), findsNothing);

      expect(sessionController.getSessionById(id), isNull);

      expect(sessionController.totalSessions, 1);
      expect(sessionController.pendingSessions, 1);

      expect(sessionController.selectedDateTotalDuration, 60);

      expect(sessionCard('Flutter Assignment'), findsNothing);

      expect(sessionCard('Database Revision'), findsOneWidget);

      expect(taskController.totalTasks, 2);

      expect(find.text('Study session deleted successfully.'), findsOneWidget);
    });
  });
}
