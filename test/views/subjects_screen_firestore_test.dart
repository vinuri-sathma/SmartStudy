import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/models/subject.dart';
import 'package:smartstudy/views/dialogs/subject_form_sheet.dart';
import 'package:smartstudy/views/screens/subjects_screen.dart';
import 'package:smartstudy/views/widgets/subject_card.dart';

class TestSubjectController extends SubjectController {
  bool backendConnected;
  bool loading = false;
  bool cached = false;
  bool pending = false;
  bool receivedSnapshot = true;
  String? databaseError;
  int retryCount = 0;

  TestSubjectController({
    this.backendConnected = true,
    super.loadSampleData = false,
  });

  @override
  bool get isBackendConnected => backendConnected;

  @override
  bool get isLoading => loading;

  @override
  bool get isFromCache => cached;

  @override
  bool get hasPendingWrites => pending;

  @override
  bool get hasReceivedSnapshot => receivedSnapshot;

  @override
  String? get errorMessage => databaseError;

  @override
  bool get hasError => databaseError != null;

  void refreshState() {
    notifyListeners();
  }

  @override
  Future<void> retryLoading() async {
    retryCount++;
    databaseError = null;
    loading = false;
    receivedSnapshot = true;
    cached = false;

    notifyListeners();
  }
}

void main() {
  late TestSubjectController controller;
  late AcademicTaskController taskController;

  const permissionError = 'You do not have permission to access subject data.';

  const synchronizationNotice =
      'Your changes will be submitted for database synchronization.';

  const pendingNotice =
      'Changes may remain pending until synchronization is completed.';

  setUp(() {
    controller = TestSubjectController();
    taskController = AcademicTaskController();
  });

  tearDown(() {
    controller.dispose();
    taskController.dispose();
  });

  void addTestSubject([String name = 'Data Structures']) {
    expect(
      controller.addSubject(
        name: name,
        difficulty: SubjectDifficulty.hard,
        colorValue: 0xFF2563EB,
      ),
      isTrue,
    );
  }

  Future<void> loadScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SubjectController>.value(value: controller),
          ChangeNotifierProvider<AcademicTaskController>.value(
            value: taskController,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SubjectsScreen(),
        ),
      ),
    );

    await tester.pump();
  }

  Future<void> openAddForm(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Add subject'));
    await tester.pumpAndSettle();

    expect(find.byType(SubjectFormSheet), findsOneWidget);
  }

  Future<void> openEditForm(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Edit subject').first);
    await tester.pumpAndSettle();

    expect(find.byType(SubjectFormSheet), findsOneWidget);
  }

  Finder formButton(String label) {
    return find.descendant(
      of: find.byType(SubjectFormSheet),
      matching: find.widgetWithText(ElevatedButton, label),
    );
  }

  Future<void> submitForm(WidgetTester tester, String label) async {
    final button = formButton(label);

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  group('Subject Firestore Loading UI Tests', () {
    testWidgets('TC984 - Display initial loading indicator', (tester) async {
      controller.loading = true;
      controller.receivedSnapshot = false;

      await loadScreen(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(find.text('Loading subjects...'), findsOneWidget);
      expect(find.text('Loading subject data...'), findsOneWidget);
    });

    testWidgets('TC985 - Disable Add Subject during initial loading', (
      tester,
    ) async {
      controller.loading = true;
      controller.receivedSnapshot = false;

      await loadScreen(tester);

      final button = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (widget) => widget is IconButton && widget.tooltip == 'Add subject',
        ),
      );

      expect(button.onPressed, isNull);
    });

    testWidgets('TC986 - Display synchronized status after loading', (
      tester,
    ) async {
      await loadScreen(tester);

      expect(find.text('Subjects synchronized'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('TC987 - Enable Add Subject after loading', (tester) async {
      await loadScreen(tester);

      final button = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (widget) => widget is IconButton && widget.tooltip == 'Add subject',
        ),
      );

      expect(button.onPressed, isNotNull);
    });

    testWidgets('TC988 - Update screen after loading completes', (
      tester,
    ) async {
      controller.loading = true;
      controller.receivedSnapshot = false;

      await loadScreen(tester);

      controller.loading = false;
      controller.receivedSnapshot = true;
      controller.refreshState();

      await tester.pumpAndSettle();

      expect(find.text('Loading subjects...'), findsNothing);
      expect(find.text('Subjects synchronized'), findsOneWidget);
      expect(find.text('No subjects yet'), findsOneWidget);
    });
  });

  group('Subject Firestore Synchronization UI Tests', () {
    testWidgets('TC989 - Display cached subject status', (tester) async {
      controller.cached = true;

      await loadScreen(tester);

      expect(find.text('Showing cached subject data'), findsOneWidget);
    });

    testWidgets('TC990 - Display pending synchronization status', (
      tester,
    ) async {
      controller.pending = true;

      await loadScreen(tester);

      expect(find.text('Changes pending synchronization'), findsOneWidget);
    });

    testWidgets('TC991 - Prioritize pending status over cached status', (
      tester,
    ) async {
      controller.cached = true;
      controller.pending = true;

      await loadScreen(tester);

      expect(find.text('Changes pending synchronization'), findsOneWidget);

      expect(find.text('Showing cached subject data'), findsNothing);
    });

    testWidgets('TC992 - Display synchronized status after pending changes', (
      tester,
    ) async {
      controller.pending = true;

      await loadScreen(tester);

      controller.pending = false;
      controller.refreshState();

      await tester.pumpAndSettle();

      expect(find.text('Subjects synchronized'), findsOneWidget);

      expect(find.text('Changes pending synchronization'), findsNothing);
    });

    testWidgets('TC993 - Display waiting status without a snapshot', (
      tester,
    ) async {
      controller.receivedSnapshot = false;

      await loadScreen(tester);

      expect(find.text('Waiting for subject data'), findsOneWidget);
    });

    testWidgets('TC994 - Display available cached subjects', (tester) async {
      addTestSubject();
      controller.cached = true;

      await loadScreen(tester);

      expect(find.text('Data Structures'), findsOneWidget);
      expect(find.byType(SubjectCard), findsOneWidget);

      expect(find.text('Showing cached subject data'), findsOneWidget);
    });

    testWidgets('TC995 - Display cached empty state', (tester) async {
      controller.cached = true;

      await loadScreen(tester);

      expect(find.text('No cached subjects'), findsOneWidget);

      expect(
        find.text('No subjects are currently available in the local cache.'),
        findsOneWidget,
      );

      expect(find.text('No subjects yet'), findsNothing);
    });

    testWidgets('TC996 - Allow subject creation with available cached data', (
      tester,
    ) async {
      controller.cached = true;

      await loadScreen(tester);

      final button = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (widget) => widget is IconButton && widget.tooltip == 'Add subject',
        ),
      );

      expect(button.onPressed, isNotNull);
    });
  });

  group('Subject Firestore Error UI Tests', () {
    testWidgets('TC997 - Display initial database error', (tester) async {
      controller.receivedSnapshot = false;
      controller.databaseError = permissionError;

      await loadScreen(tester);

      expect(find.text('Unable to load subjects'), findsOneWidget);
      expect(find.text(permissionError), findsWidgets);
    });

    testWidgets('TC998 - Display retry button after loading failure', (
      tester,
    ) async {
      controller.receivedSnapshot = false;
      controller.databaseError = permissionError;

      await loadScreen(tester);

      expect(find.text('Retry'), findsOneWidget);

      expect(find.byTooltip('Retry synchronization'), findsOneWidget);
    });

    testWidgets('TC999 - Retry loading using the error state button', (
      tester,
    ) async {
      controller.receivedSnapshot = false;
      controller.databaseError = permissionError;

      await loadScreen(tester);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(controller.retryCount, 1);
      expect(find.text('Unable to load subjects'), findsNothing);
      expect(find.text('Subjects synchronized'), findsOneWidget);
    });

    testWidgets('TC1000 - Retry loading using synchronization button', (
      tester,
    ) async {
      controller.databaseError = permissionError;

      await loadScreen(tester);

      await tester.tap(find.byTooltip('Retry synchronization'));

      await tester.pumpAndSettle();

      expect(controller.retryCount, 1);
      expect(find.text(permissionError), findsNothing);
      expect(find.text('Subjects synchronized'), findsOneWidget);
    });

    testWidgets('TC1001 - Preserve available subjects during database errors', (
      tester,
    ) async {
      addTestSubject();
      controller.databaseError = permissionError;

      await loadScreen(tester);

      expect(find.text('Data Structures'), findsOneWidget);
      expect(find.byType(SubjectCard), findsOneWidget);
      expect(find.text(permissionError), findsOneWidget);
    });

    testWidgets('TC1002 - Disable Add Subject during database errors', (
      tester,
    ) async {
      controller.databaseError = permissionError;

      await loadScreen(tester);

      final button = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (widget) => widget is IconButton && widget.tooltip == 'Add subject',
        ),
      );

      expect(button.onPressed, isNull);
    });

    testWidgets('TC1003 - Prioritize database errors over pending status', (
      tester,
    ) async {
      controller.pending = true;
      controller.cached = true;
      controller.databaseError = permissionError;

      await loadScreen(tester);

      expect(find.text(permissionError), findsOneWidget);

      expect(find.text('Changes pending synchronization'), findsNothing);
    });
  });

  group('Subject Firestore Form UI Tests', () {
    testWidgets('TC1004 - Display synchronization notice in Add Subject form', (
      tester,
    ) async {
      await loadScreen(tester);
      await openAddForm(tester);

      expect(find.text(synchronizationNotice), findsOneWidget);
    });

    testWidgets(
      'TC1005 - Display synchronization notice in Edit Subject form',
      (tester) async {
        addTestSubject();

        await loadScreen(tester);
        await openEditForm(tester);

        expect(find.text(synchronizationNotice), findsOneWidget);
      },
    );

    testWidgets('TC1006 - Display pending notice in cached Add Subject form', (
      tester,
    ) async {
      controller.cached = true;

      await loadScreen(tester);
      await openAddForm(tester);

      expect(find.text(pendingNotice), findsOneWidget);
    });

    testWidgets(
      'TC1007 - Display pending notice during unsynchronized writes',
      (tester) async {
        controller.pending = true;

        await loadScreen(tester);
        await openAddForm(tester);

        expect(find.text(pendingNotice), findsOneWidget);
      },
    );

    testWidgets('TC1008 - Disable form submission when database error occurs', (
      tester,
    ) async {
      await loadScreen(tester);
      await openAddForm(tester);

      controller.databaseError = permissionError;
      controller.refreshState();

      await tester.pumpAndSettle();

      final button = tester.widget<ElevatedButton>(formButton('Add Subject'));

      expect(button.onPressed, isNull);
    });

    testWidgets('TC1009 - Display database error inside an open form', (
      tester,
    ) async {
      await loadScreen(tester);
      await openAddForm(tester);

      controller.databaseError = permissionError;
      controller.refreshState();

      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(SubjectFormSheet),
          matching: find.text(permissionError),
        ),
        findsOneWidget,
      );
    });

    testWidgets('TC1010 - Re-enable form submission after error recovery', (
      tester,
    ) async {
      await loadScreen(tester);
      await openAddForm(tester);

      controller.databaseError = permissionError;
      controller.refreshState();

      await tester.pumpAndSettle();

      controller.databaseError = null;
      controller.refreshState();

      await tester.pumpAndSettle();

      final button = tester.widget<ElevatedButton>(formButton('Add Subject'));

      expect(button.onPressed, isNotNull);
    });

    testWidgets('TC1011 - Display waiting notice when loading starts', (
      tester,
    ) async {
      await loadScreen(tester);
      await openAddForm(tester);

      controller.loading = true;
      controller.refreshState();

      await tester.pumpAndSettle();

      expect(find.text('Waiting for subject data to load.'), findsOneWidget);

      final button = tester.widget<ElevatedButton>(formButton('Add Subject'));

      expect(button.onPressed, isNull);
    });
  });

  group('Subject Firestore Submission UI Tests', () {
    testWidgets(
      'TC1012 - Display accurate subject creation submission message',
      (tester) async {
        await loadScreen(tester);
        await openAddForm(tester);

        await tester.enterText(
          find.byType(TextFormField),
          'Database Management',
        );

        await submitForm(tester, 'Add Subject');

        expect(
          find.text('Subject creation submitted for synchronization.'),
          findsOneWidget,
        );

        expect(find.text('Subject added successfully.'), findsNothing);

        expect(controller.totalSubjects, 1);
      },
    );

    testWidgets('TC1013 - Display accurate subject update submission message', (
      tester,
    ) async {
      addTestSubject();

      await loadScreen(tester);
      await openEditForm(tester);

      await tester.enterText(
        find.byType(TextFormField),
        'Advanced Data Structures',
      );

      await submitForm(tester, 'Save Changes');

      expect(
        find.text('Subject update submitted for synchronization.'),
        findsOneWidget,
      );

      expect(find.text('Subject updated successfully.'), findsNothing);

      expect(controller.subjects.first.name, 'Advanced Data Structures');
    });

    testWidgets(
      'TC1014 - Display accurate subject deletion submission message',
      (tester) async {
        addTestSubject();

        await loadScreen(tester);

        await tester.tap(find.byTooltip('Delete subject').first);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(
          find.text('Subject deletion submitted for synchronization.'),
          findsOneWidget,
        );

        expect(find.text('Subject deleted successfully.'), findsNothing);

        expect(controller.subjects, isEmpty);
      },
    );
  });

  group('Subject In-Memory Compatibility UI Tests', () {
    testWidgets('TC1015 - Hide synchronization status in local mode', (
      tester,
    ) async {
      controller.backendConnected = false;

      await loadScreen(tester);

      expect(find.text('Subjects synchronized'), findsNothing);

      expect(find.text('Showing cached subject data'), findsNothing);

      expect(find.text('No subjects yet'), findsOneWidget);
    });

    testWidgets('TC1016 - Hide database notice in local Add Subject form', (
      tester,
    ) async {
      controller.backendConnected = false;

      await loadScreen(tester);
      await openAddForm(tester);

      expect(find.text(synchronizationNotice), findsNothing);
      expect(find.text(pendingNotice), findsNothing);
    });

    testWidgets('TC1017 - Preserve local subject creation success message', (
      tester,
    ) async {
      controller.backendConnected = false;

      await loadScreen(tester);
      await openAddForm(tester);

      await tester.enterText(find.byType(TextFormField), 'Database Management');

      await submitForm(tester, 'Add Subject');

      expect(find.text('Subject added successfully.'), findsOneWidget);

      expect(controller.totalSubjects, 1);
    });

    testWidgets('TC1018 - Preserve local subject update success message', (
      tester,
    ) async {
      controller.backendConnected = false;
      addTestSubject();

      await loadScreen(tester);
      await openEditForm(tester);

      await tester.enterText(find.byType(TextFormField), 'Updated Subject');

      await submitForm(tester, 'Save Changes');

      expect(find.text('Subject updated successfully.'), findsOneWidget);

      expect(controller.subjects.first.name, 'Updated Subject');
    });

    testWidgets('TC1019 - Preserve local subject deletion success message', (
      tester,
    ) async {
      controller.backendConnected = false;
      addTestSubject();

      await loadScreen(tester);

      await tester.tap(find.byTooltip('Delete subject').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Subject deleted successfully.'), findsOneWidget);

      expect(controller.subjects, isEmpty);
    });
  });
}
