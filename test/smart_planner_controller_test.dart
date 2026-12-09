import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/smart_planner_controller.dart';
import 'package:smartstudy/controllers/study_preferences_controller.dart';
import 'package:smartstudy/controllers/study_session_controller.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/models/generated_study_session.dart';

void main() {
  final now = DateTime(2026, 12, 9, 8);
  final today = DateTime(2026, 12, 9);
  final deadline = DateTime(2026, 12, 15, 18);

  late AcademicTaskController taskController;
  late StudySessionController sessionController;
  late StudyPreferencesController preferencesController;
  late SmartPlannerController plannerController;

  setUp(() {
    withClock(Clock.fixed(now), () {
      taskController = AcademicTaskController();

      sessionController = StudySessionController(taskController);

      preferencesController = StudyPreferencesController();

      plannerController = SmartPlannerController(
        taskController,
        sessionController,
        preferencesController,
      );
    });
  });

  tearDown(() {
    plannerController.dispose();
    preferencesController.dispose();
    sessionController.dispose();
    taskController.dispose();
  });

  void fixedTimeTest(String name, void Function() body) {
    test(name, () {
      withClock(Clock.fixed(now), body);
    });
  }

  AcademicTask addTask({
    String title = 'Mobile App Assignment',
    int duration = 120,
    DateTime? taskDeadline,
  }) {
    final added = taskController.addTask(
      title: title,
      subjectId: 'subject_1',
      type: TaskType.assignment,
      description: 'Test academic task',
      deadline: taskDeadline ?? deadline,
      estimatedDuration: duration,
      importance: TaskImportance.high,
      difficulty: TaskDifficulty.medium,
    );

    expect(added, isTrue);

    return taskController.tasks.last;
  }

  void configurePreferences({
    int startMinutes = 540,
    int endMinutes = 720,
    bool save = true,
  }) {
    preferencesController.setDayAvailability(DateTime.wednesday, true);

    preferencesController.addTimeSlot(
      weekday: DateTime.wednesday,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
    );

    if (save) {
      preferencesController.savePreferences();
    }
  }

  AcademicTask preparePlanner({int duration = 120, DateTime? taskDeadline}) {
    final task = addTask(duration: duration, taskDeadline: taskDeadline);

    configurePreferences();

    return task;
  }

  GeneratedStudySession createGeneratedSession({
    required AcademicTask task,
    required DateTime start,
    required DateTime end,
  }) {
    return GeneratedStudySession(
      taskId: task.id,
      taskTitle: task.title,
      subjectId: task.subjectId,
      studyDate: DateTime(start.year, start.month, start.day),
      startTime: start,
      endTime: end,
      priorityScore: 82,
    );
  }

  group('Smart Planner Controller Tests', () {
    fixedTimeTest('TC743 - Default seven-day planning period', () {
      expect(plannerController.startDate, today);

      expect(plannerController.endDate, DateTime(2026, 12, 15));

      expect(plannerController.planningDays, 7);
      expect(plannerController.hasGeneratedPlan, isFalse);
      expect(plannerController.isBusy, isFalse);
    });

    fixedTimeTest('TC744 - Rejects invalid planning periods', () {
      expect(
        plannerController.setPlanningPeriod(
          startDate: DateTime(2026, 12, 8),
          endDate: today,
        ),
        isFalse,
      );

      expect(plannerController.hasError, isTrue);

      expect(
        plannerController.setPlanningPeriod(
          startDate: today,
          endDate: DateTime(2026, 12, 8),
        ),
        isFalse,
      );

      expect(plannerController.setPlanningDays(31), isFalse);

      expect(plannerController.planningDays, 7);

      expect(plannerController.setPlanningDays(30), isTrue);

      expect(plannerController.planningDays, 30);
      expect(plannerController.hasError, isFalse);
    });

    fixedTimeTest('TC745 - Rejects generation without academic tasks', () {
      configurePreferences();

      expect(plannerController.canGenerate, isFalse);
      expect(plannerController.generatePlan(), isFalse);
      expect(plannerController.hasGeneratedPlan, isFalse);

      expect(
        plannerController.errorMessage,
        'Please add an incomplete academic task first.',
      );
    });

    fixedTimeTest('TC746 - Rejects generation without saved preferences', () {
      addTask();

      configurePreferences(save: false);

      expect(plannerController.hasUnsavedPreferences, isTrue);

      expect(plannerController.hasAvailableStudyTime, isFalse);

      expect(plannerController.canGenerate, isFalse);
      expect(plannerController.generatePlan(), isFalse);

      expect(
        plannerController.errorMessage,
        'Please configure and save your available study time first.',
      );

      preferencesController.savePreferences();

      expect(plannerController.canGenerate, isTrue);
    });

    fixedTimeTest('TC747 - Generates a valid study plan', () {
      final task = preparePlanner();

      expect(plannerController.canGenerate, isTrue);
      expect(plannerController.generatePlan(), isTrue);
      expect(plannerController.hasGeneratedPlan, isTrue);
      expect(plannerController.hasGeneratedSessions, isTrue);
      expect(plannerController.hasError, isFalse);
      expect(plannerController.canSavePlan, isTrue);

      final plan = plannerController.generatedPlan!;
      final session = plan.generatedSessions.single;

      expect(plan.totalScheduledMinutes, 120);
      expect(plan.unscheduledTasks, isEmpty);

      expect(session.taskId, task.id);

      expect(session.startTime, DateTime(2026, 12, 9, 9));

      expect(session.endTime, DateTime(2026, 12, 9, 11));
    });

    fixedTimeTest('TC748 - Preview preserves existing sessions', () {
      final task = preparePlanner();

      expect(
        sessionController.addSession(
          taskId: task.id,
          studyDate: today,
          startTime: DateTime(2026, 12, 9, 9),
          endTime: DateTime(2026, 12, 9, 10),
          notes: 'Existing session',
        ),
        isTrue,
      );

      final originalSessions = sessionController.sessions;

      expect(plannerController.generatePlan(), isTrue);

      expect(sessionController.sessions, orderedEquals(originalSessions));

      final plan = plannerController.generatedPlan!;

      expect(plan.totalScheduledMinutes, 60);

      expect(
        plan.generatedSessions.single.startTime,
        DateTime(2026, 12, 9, 10),
      );

      expect(sessionController.totalSessions, 1);
    });

    fixedTimeTest('TC749 - Saves generated study plan successfully', () {
      final task = preparePlanner();

      expect(plannerController.generatePlan(), isTrue);

      final generated =
          plannerController.generatedPlan!.generatedSessions.single;

      expect(plannerController.saveGeneratedPlan(), isTrue);

      expect(sessionController.totalSessions, 1);

      final saved = sessionController.sessions.single;

      expect(saved.taskId, task.id);
      expect(saved.startTime, generated.startTime);
      expect(saved.endTime, generated.endTime);
      expect(saved.durationInMinutes, 120);
      expect(saved.isCompleted, isFalse);

      expect(saved.notes, 'Generated by Smart Study Planner');

      expect(plannerController.hasGeneratedPlan, isFalse);
      expect(plannerController.hasSuccessMessage, isTrue);
      expect(plannerController.lastSavedSessionCount, 1);
      expect(plannerController.isSaving, isFalse);
    });

    fixedTimeTest('TC750 - Prevents duplicate saving and allocation', () {
      preparePlanner();

      expect(plannerController.generatePlan(), isTrue);
      expect(plannerController.saveGeneratedPlan(), isTrue);

      final savedSessions = sessionController.sessions;

      expect(plannerController.saveGeneratedPlan(), isFalse);

      expect(plannerController.generatePlan(), isTrue);

      expect(plannerController.generatedPlan!.generatedSessions, isEmpty);

      expect(plannerController.canSavePlan, isFalse);
      expect(plannerController.saveGeneratedPlan(), isFalse);

      expect(sessionController.sessions, orderedEquals(savedSessions));
    });

    fixedTimeTest('TC751 - Detects outdated plan after task modification', () {
      final task = preparePlanner();

      expect(plannerController.generatePlan(), isTrue);

      expect(
        taskController.updateTask(
          id: task.id,
          title: task.title,
          subjectId: task.subjectId,
          type: task.type,
          description: task.description,
          deadline: task.deadline,
          estimatedDuration: 180,
          importance: task.importance,
          difficulty: task.difficulty,
        ),
        isTrue,
      );

      expect(plannerController.isPlanOutdated, isTrue);
      expect(plannerController.canSavePlan, isFalse);
      expect(plannerController.saveGeneratedPlan(), isFalse);
      expect(sessionController.sessions, isEmpty);

      expect(
        plannerController.errorMessage,
        'The study plan is outdated. Please generate it again.',
      );

      expect(plannerController.generatePlan(), isTrue);
      expect(plannerController.isPlanOutdated, isFalse);

      expect(plannerController.generatedPlan!.totalScheduledMinutes, 180);
    });

    fixedTimeTest(
      'TC752 - Detects outdated plan after session modification',
      () {
        final task = preparePlanner();

        expect(plannerController.generatePlan(), isTrue);

        expect(
          sessionController.addSession(
            taskId: task.id,
            studyDate: today,
            startTime: DateTime(2026, 12, 9, 9),
            endTime: DateTime(2026, 12, 9, 10),
            notes: 'Manually added session',
          ),
          isTrue,
        );

        expect(plannerController.isPlanOutdated, isTrue);
        expect(plannerController.canSavePlan, isFalse);
        expect(plannerController.saveGeneratedPlan(), isFalse);

        expect(sessionController.totalSessions, 1);

        expect(plannerController.generatePlan(), isTrue);

        expect(plannerController.generatedPlan!.totalScheduledMinutes, 60);
      },
    );

    fixedTimeTest(
      'TC753 - Detects outdated plan after saved preferences change',
      () {
        preparePlanner();

        expect(plannerController.generatePlan(), isTrue);

        preferencesController.setDayAvailability(DateTime.thursday, true);

        preferencesController.addTimeSlot(
          weekday: DateTime.thursday,
          startMinutes: 540,
          endMinutes: 660,
        );

        expect(plannerController.hasUnsavedPreferences, isTrue);

        expect(plannerController.isPlanOutdated, isFalse);

        preferencesController.savePreferences();

        expect(plannerController.isPlanOutdated, isTrue);
        expect(plannerController.canSavePlan, isFalse);
        expect(plannerController.saveGeneratedPlan(), isFalse);

        expect(sessionController.sessions, isEmpty);
      },
    );

    fixedTimeTest('TC754 - Clearing plan preserves saved sessions', () {
      preparePlanner();

      expect(plannerController.generatePlan(), isTrue);
      expect(plannerController.saveGeneratedPlan(), isTrue);

      final savedSessions = sessionController.sessions;

      addTask(title: 'Database Revision', duration: 60);

      expect(plannerController.generatePlan(), isTrue);
      expect(plannerController.hasGeneratedSessions, isTrue);

      plannerController.clearGeneratedPlan();

      expect(plannerController.hasGeneratedPlan, isFalse);
      expect(plannerController.hasError, isFalse);
      expect(plannerController.hasSuccessMessage, isFalse);
      expect(plannerController.canSavePlan, isFalse);

      expect(sessionController.sessions, orderedEquals(savedSessions));
    });
  });

  group('Generated Session Batch Validation Tests', () {
    fixedTimeTest('TC755 - Rejects overlapping generated sessions', () {
      final task = preparePlanner();

      final generatedSessions = [
        createGeneratedSession(
          task: task,
          start: DateTime(2026, 12, 9, 9),
          end: DateTime(2026, 12, 9, 10),
        ),
        createGeneratedSession(
          task: task,
          start: DateTime(2026, 12, 9, 9, 30),
          end: DateTime(2026, 12, 9, 10, 30),
        ),
      ];

      expect(
        sessionController.validateGeneratedSessions(generatedSessions),
        'Generated study sessions overlap with each other.',
      );

      expect(
        sessionController.addGeneratedSessions(generatedSessions),
        isFalse,
      );

      expect(sessionController.sessions, isEmpty);
    });

    fixedTimeTest('TC756 - Rejects generated session beyond task deadline', () {
      final task = preparePlanner(taskDeadline: DateTime(2026, 12, 9, 10));

      final generatedSessions = [
        createGeneratedSession(
          task: task,
          start: DateTime(2026, 12, 9, 9),
          end: DateTime(2026, 12, 9, 11),
        ),
      ];

      expect(
        sessionController.validateGeneratedSessions(generatedSessions),
        'A generated session exceeds its task deadline.',
      );

      expect(
        sessionController.addGeneratedSessions(generatedSessions),
        isFalse,
      );

      expect(sessionController.sessions, isEmpty);
    });

    fixedTimeTest('TC757 - Invalid batch does not partially save sessions', () {
      final task = preparePlanner();

      expect(
        sessionController.addSession(
          taskId: task.id,
          studyDate: today,
          startTime: DateTime(2026, 12, 9, 11),
          endTime: DateTime(2026, 12, 9, 11, 30),
          notes: 'Existing session',
        ),
        isTrue,
      );

      final originalSessions = sessionController.sessions;

      final validSession = createGeneratedSession(
        task: task,
        start: DateTime(2026, 12, 9, 9),
        end: DateTime(2026, 12, 9, 10),
      );

      final invalidSession = createGeneratedSession(
        task: task,
        start: DateTime(2026, 12, 9, 11),
        end: DateTime(2026, 12, 9, 12),
      );

      expect(
        sessionController.addGeneratedSessions([validSession, invalidSession]),
        isFalse,
      );

      expect(sessionController.sessions, orderedEquals(originalSessions));

      expect(sessionController.totalSessions, 1);

      expect(sessionController.addGeneratedSessions([validSession]), isTrue);

      expect(sessionController.totalSessions, 2);

      expect(sessionController.sessions.last.id, 'session_2');
    });
  });
}
