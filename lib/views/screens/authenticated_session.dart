import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/academic_task_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/smart_planner_controller.dart';
import '../../controllers/study_preferences_controller.dart';
import '../../controllers/study_session_controller.dart';
import '../../controllers/subject_controller.dart';
import '../../controllers/sync_controller.dart';
import '../../services/academic_task_service.dart';
import '../../services/study_preferences_service.dart';
import '../../services/study_session_service.dart';
import '../../services/subject_service.dart';
import 'main_navigation_screen.dart';

class AuthenticatedSession extends StatelessWidget {
  final bool enableFirestore;

  const AuthenticatedSession({super.key, this.enableFirestore = false});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) {
            final userId = context.read<AuthController>().userId;

            return SubjectController(
              loadSampleData: false,
              service: enableFirestore ? SubjectService(userId: userId) : null,
            );
          },
        ),
        ChangeNotifierProvider(
          create: (context) {
            final userId = context.read<AuthController>().userId;

            return AcademicTaskController(
              service: enableFirestore
                  ? AcademicTaskService(userId: userId)
                  : null,
            );
          },
        ),
        ChangeNotifierProvider(
          create: (context) {
            final userId = context.read<AuthController>().userId;

            return StudySessionController(
              context.read<AcademicTaskController>(),
              service: enableFirestore
                  ? StudySessionService(userId: userId)
                  : null,
            );
          },
        ),
        ChangeNotifierProvider(
          create: (context) {
            final userId = context.read<AuthController>().userId;

            return StudyPreferencesController(
              service: enableFirestore
                  ? StudyPreferencesService(userId: userId)
                  : null,
            );
          },
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => SyncController(
            context.read<SubjectController>(),
            context.read<AcademicTaskController>(),
            context.read<StudySessionController>(),
            context.read<StudyPreferencesController>(),
            enableFirestore: enableFirestore,
          ),
        ),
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
