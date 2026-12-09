import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/academic_task_controller.dart';
import '../../controllers/smart_planner_controller.dart';
import '../../controllers/study_preferences_controller.dart';
import '../../controllers/study_session_controller.dart';
import '../../controllers/subject_controller.dart';
import 'main_navigation_screen.dart';

class AuthenticatedSession extends StatelessWidget {
  const AuthenticatedSession({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SubjectController(loadSampleData: false),
        ),
        ChangeNotifierProvider(create: (_) => AcademicTaskController()),
        ChangeNotifierProvider(
          create: (context) =>
              StudySessionController(context.read<AcademicTaskController>()),
        ),
        ChangeNotifierProvider(create: (_) => StudyPreferencesController()),
        ChangeNotifierProvider(
          create: (context) => SmartPlannerController(
            context.read<AcademicTaskController>(),
            context.read<StudySessionController>(),
            context.read<StudyPreferencesController>(),
          ),
        ),
      ],
      child: Navigator(
        onGenerateRoute: (settings) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const MainNavigationScreen(),
          );
        },
      ),
    );
  }
}
