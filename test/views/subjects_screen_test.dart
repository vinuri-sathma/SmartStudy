import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/core/theme/app_theme.dart';
import 'package:smartstudy/views/screens/subjects_screen.dart';
import 'package:smartstudy/views/widgets/subject_card.dart';
import 'package:smartstudy/views/dialogs/subject_form_sheet.dart';
import 'package:smartstudy/views/dialogs/subject_details_sheet.dart';

void main() {
  Future<void> loadScreen(
    WidgetTester tester, {
    bool loadSampleData = true,
  }) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => SubjectController(loadSampleData: loadSampleData),
          ),
          ChangeNotifierProvider(create: (_) => AcademicTaskController()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SubjectsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  group('Subjects Screen Widget Tests', () {
    testWidgets('TC84 - Display My Subjects screen', (tester) async {
      await loadScreen(tester);

      expect(find.text('My Subjects'), findsOneWidget);
      expect(find.text('Manage your academic subjects'), findsOneWidget);
      expect(find.text('Total Subjects'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('TC85 - Display sample subject card', (tester) async {
      await loadScreen(tester);

      expect(find.text('Mobile Application Development'), findsOneWidget);
      expect(find.byType(SubjectCard), findsWidgets);
    });

    testWidgets('TC86 - Search subjects by name', (tester) async {
      await loadScreen(tester);

      await tester.enterText(find.byType(TextField), 'Database');
      await tester.pumpAndSettle();

      expect(find.text('Database Management'), findsOneWidget);
      expect(find.text('Mobile Application Development'), findsNothing);
      expect(find.text('Search Results'), findsOneWidget);
    });

    testWidgets('TC87 - Display no search results', (tester) async {
      await loadScreen(tester);

      await tester.enterText(find.byType(TextField), 'Unknown Subject');
      await tester.pumpAndSettle();

      expect(find.text('No subjects found'), findsOneWidget);
      expect(find.byType(SubjectCard), findsNothing);
    });

    testWidgets('TC88 - Clear subject search', (tester) async {
      await loadScreen(tester);

      await tester.enterText(find.byType(TextField), 'Database');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();

      expect(find.text('All Subjects'), findsOneWidget);
      expect(find.text('Mobile Application Development'), findsOneWidget);
    });

    testWidgets('TC89 - Open Add Subject popup', (tester) async {
      await loadScreen(tester);

      await tester.tap(find.byTooltip('Add subject'));
      await tester.pumpAndSettle();

      expect(find.byType(SubjectFormSheet), findsOneWidget);
      expect(find.text('Subject Code (Optional)'), findsNothing);
    });

    testWidgets('TC90 - Open subject details by tapping card', (tester) async {
      await loadScreen(tester);

      await tester.tap(find.text('Mobile Application Development'));
      await tester.pumpAndSettle();

      expect(find.byType(SubjectDetailsSheet), findsOneWidget);
      expect(find.text('Subject Code'), findsNothing);
    });

    testWidgets('TC91 - Open Edit Subject popup', (tester) async {
      await loadScreen(tester);

      await tester.tap(find.byTooltip('Edit subject').first);
      await tester.pumpAndSettle();

      expect(find.byType(SubjectFormSheet), findsOneWidget);
      expect(find.byType(SubjectDetailsSheet), findsNothing);
      expect(find.text('Save Changes'), findsOneWidget);
    });

    testWidgets('TC92 - Open Delete confirmation dialog', (tester) async {
      await loadScreen(tester);

      await tester.tap(find.byTooltip('Delete subject').first);
      await tester.pumpAndSettle();

      expect(find.text('Delete Subject?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('TC93 - Cancel subject deletion', (tester) async {
      await loadScreen(tester);

      await tester.tap(find.byTooltip('Delete subject').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Subject?'), findsNothing);
      expect(find.text('Mobile Application Development'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('TC94 - Confirm subject deletion', (tester) async {
      await loadScreen(tester);

      await tester.tap(find.byTooltip('Delete subject').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Mobile Application Development'), findsNothing);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Subject deleted successfully.'), findsOneWidget);
    });

    testWidgets('TC95 - Display empty subject state', (tester) async {
      await loadScreen(tester, loadSampleData: false);

      expect(find.text('No subjects yet'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.byType(SubjectCard), findsNothing);
    });
  });
}
