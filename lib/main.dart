import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/academic_task_controller.dart';
import 'controllers/study_preferences_controller.dart';
import 'controllers/study_session_controller.dart';
import 'controllers/subject_controller.dart';
import 'core/theme/app_theme.dart';
import 'views/screens/login_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SubjectController()),
        ChangeNotifierProvider(create: (_) => AcademicTaskController()),
        ChangeNotifierProvider(
          create: (context) =>
              StudySessionController(context.read<AcademicTaskController>()),
        ),
        ChangeNotifierProvider(create: (_) => StudyPreferencesController()),
      ],
      child: MaterialApp(
        title: 'SmartStudy',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const LoginScreen(),
      ),
    );
  }
}
