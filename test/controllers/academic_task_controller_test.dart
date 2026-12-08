import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/models/academic_task.dart';
import 'package:smartstudy/models/subject.dart';

void main() {
  late AcademicTaskController controller;
  late DateTime now;

  setUp(() {
    controller = AcademicTaskController();
    now = DateTime.now();
  });

  tearDown(() {
    controller.dispose();
  });

  bool addTestTask({
    String title = 'Flutter Assignment',
    String subjectId = 'subject_1',
    TaskType type = TaskType.assignment,
    String description = 'Complete the Flutter assignment',
    DateTime? deadline,
    int estimatedDuration = 120,
    TaskImportance importance = TaskImportance.high,
    TaskDifficulty difficulty = TaskDifficulty.medium,
  }) {
    return controller.addTask(
      title: title,
      subjectId: subjectId,
      type: type,
      description: description,
      deadline: deadline ?? now.add(const Duration(hours: 12)),
      estimatedDuration: estimatedDuration,
      importance: importance,
      difficulty: difficulty,
    );
  }

  bool updateTestTask({
    required String id,
    String title = 'Updated Assignment',
    String subjectId = 'subject_2',
    TaskType type = TaskType.coursework,
    String description = 'Updated task description',
    DateTime? deadline,
    int estimatedDuration = 180,
    TaskImportance importance = TaskImportance.medium,
    TaskDifficulty difficulty = TaskDifficulty.hard,
  }) {
    return controller.updateTask(
      id: id,
      title: title,
      subjectId: subjectId,
      type: type,
      description: description,
      deadline: deadline ?? now.add(const Duration(days: 5)),
      estimatedDuration: estimatedDuration,
      importance: importance,
      difficulty: difficulty,
    );
  }

  void addSampleTasks() {
    addTestTask();

    addTestTask(
      title: 'Database Revision',
      subjectId: 'subject_2',
      type: TaskType.revision,
      deadline: now.add(const Duration(days: 5)),
      estimatedDuration: 90,
      importance: TaskImportance.medium,
      difficulty: TaskDifficulty.medium,
    );

    addTestTask(
      title: 'Website Design',
      subjectId: 'subject_3',
      type: TaskType.project,
      deadline: now.add(const Duration(days: 20)),
      estimatedDuration: 60,
      importance: TaskImportance.low,
      difficulty: TaskDifficulty.easy,
    );
  }

  group('Academic Task Controller Tests', () {
    test('TC191 - Initialize empty controller', () {
      expect(controller.tasks, isEmpty);
      expect(controller.filteredTasks, isEmpty);
      expect(controller.totalTasks, 0);
      expect(controller.pendingTasks, 0);
      expect(controller.completedTasks, 0);
      expect(controller.overdueTasks, 0);
      expect(controller.searchQuery, isEmpty);
      expect(controller.selectedSubjectId, isNull);
      expect(controller.selectedPriority, isNull);
      expect(controller.selectedStatus, TaskStatusFilter.all);
    });

    test('TC192 - Add valid academic task', () {
      final result = addTestTask();

      expect(result, isTrue);
      expect(controller.totalTasks, 1);

      final task = controller.tasks.first;

      expect(task.title, 'Flutter Assignment');
      expect(task.subjectId, 'subject_1');
      expect(task.type, TaskType.assignment);
      expect(task.description, 'Complete the Flutter assignment');
      expect(task.deadline, now.add(const Duration(hours: 12)));
      expect(task.estimatedDuration, 120);
      expect(task.importance, TaskImportance.high);
      expect(task.difficulty, TaskDifficulty.medium);
      expect(task.isCompleted, isFalse);
      expect(task.createdAt, task.updatedAt);
      expect(controller.getPriorityScore(task), 92);
      expect(controller.getTaskPriority(task), TaskPriority.high);
    });

    test('TC193 - Reject empty task title', () {
      expect(addTestTask(title: ''), isFalse);
      expect(controller.totalTasks, 0);
    });

    test('TC194 - Reject whitespace-only task title', () {
      expect(addTestTask(title: '   '), isFalse);
      expect(controller.totalTasks, 0);
    });

    test('TC195 - Reject empty subject ID', () {
      expect(addTestTask(subjectId: ''), isFalse);
      expect(addTestTask(subjectId: '   '), isFalse);
      expect(controller.totalTasks, 0);
    });

    test('TC196 - Reject zero estimated duration', () {
      expect(addTestTask(estimatedDuration: 0), isFalse);
      expect(controller.totalTasks, 0);
    });

    test('TC197 - Reject negative estimated duration', () {
      expect(addTestTask(estimatedDuration: -30), isFalse);
      expect(controller.totalTasks, 0);
    });

    test('TC198 - Reject past deadline', () {
      final result = addTestTask(
        deadline: now.subtract(const Duration(days: 1)),
      );

      expect(result, isFalse);
      expect(controller.totalTasks, 0);
    });

    test('TC199 - Trim title and description before saving', () {
      final result = addTestTask(
        title: '  Flutter Assignment  ',
        description: '  Complete the assignment  ',
      );

      expect(result, isTrue);
      expect(controller.tasks.first.title, 'Flutter Assignment');
      expect(controller.tasks.first.description, 'Complete the assignment');
    });

    test('TC200 - Generate unique task IDs', () {
      addTestTask();
      addTestTask(title: 'Database Revision');

      expect(controller.totalTasks, 2);
      expect(controller.tasks[0].id, isNot(controller.tasks[1].id));
    });

    test('TC201 - Retrieve task by ID', () {
      addTestTask();

      final task = controller.tasks.first;
      final retrievedTask = controller.getTaskById(task.id);

      expect(retrievedTask, isNotNull);
      expect(retrievedTask, task);
    });

    test('TC202 - Handle unknown task ID', () {
      expect(controller.getTaskById('invalid_id'), isNull);
      expect(controller.toggleTaskCompletion('invalid_id'), isFalse);
    });

    test('TC203 - Update existing academic task', () {
      addTestTask();

      final id = controller.tasks.first.id;

      controller.toggleTaskCompletion(id);

      final original = controller.getTaskById(id)!;

      final result = updateTestTask(id: id);

      final updated = controller.getTaskById(id)!;

      expect(result, isTrue);
      expect(updated.id, original.id);
      expect(updated.title, 'Updated Assignment');
      expect(updated.subjectId, 'subject_2');
      expect(updated.type, TaskType.coursework);
      expect(updated.description, 'Updated task description');
      expect(updated.deadline, now.add(const Duration(days: 5)));
      expect(updated.estimatedDuration, 180);
      expect(updated.importance, TaskImportance.medium);
      expect(updated.difficulty, TaskDifficulty.hard);
      expect(updated.createdAt, original.createdAt);
      expect(updated.updatedAt.isBefore(original.updatedAt), isFalse);
      expect(updated.isCompleted, isTrue);
      expect(controller.totalTasks, 1);
    });

    test('TC204 - Reject invalid task update', () {
      addTestTask();

      final original = controller.tasks.first;

      expect(updateTestTask(id: original.id, title: ''), isFalse);

      expect(updateTestTask(id: original.id, title: '   '), isFalse);

      expect(updateTestTask(id: original.id, subjectId: ''), isFalse);

      expect(updateTestTask(id: original.id, subjectId: '   '), isFalse);

      expect(updateTestTask(id: original.id, estimatedDuration: 0), isFalse);

      expect(updateTestTask(id: original.id, estimatedDuration: -10), isFalse);

      expect(controller.getTaskById(original.id), original);
    });

    test('TC205 - Reject update for unknown task ID', () {
      final result = updateTestTask(id: 'invalid_id');

      expect(result, isFalse);
      expect(controller.totalTasks, 0);
    });

    test('TC206 - Reject update to past deadline', () {
      addTestTask();

      final original = controller.tasks.first;

      final result = updateTestTask(
        id: original.id,
        deadline: now.subtract(const Duration(days: 1)),
      );

      expect(result, isFalse);
      expect(controller.getTaskById(original.id), original);
    });

    test('TC207 - Mark task as completed', () {
      addTestTask();

      final id = controller.tasks.first.id;

      expect(controller.toggleTaskCompletion(id), isTrue);
      expect(controller.getTaskById(id)!.isCompleted, isTrue);
      expect(controller.completedTasks, 1);
      expect(controller.pendingTasks, 0);
    });

    test('TC208 - Mark completed task as pending', () {
      addTestTask();

      final id = controller.tasks.first.id;

      controller.toggleTaskCompletion(id);

      expect(controller.toggleTaskCompletion(id), isTrue);
      expect(controller.getTaskById(id)!.isCompleted, isFalse);
      expect(controller.completedTasks, 0);
      expect(controller.pendingTasks, 1);
    });

    test('TC209 - Calculate task summary counts', () {
      addSampleTasks();

      controller.toggleTaskCompletion(controller.tasks.last.id);

      expect(controller.totalTasks, 3);
      expect(controller.pendingTasks, 2);
      expect(controller.completedTasks, 1);
      expect(controller.overdueTasks, 0);
    });

    test('TC210 - Delete existing task', () {
      addTestTask();

      final id = controller.tasks.first.id;

      expect(controller.deleteTask(id), isTrue);
      expect(controller.totalTasks, 0);
      expect(controller.getTaskById(id), isNull);
    });

    test('TC211 - Reject deletion of unknown task', () {
      addTestTask();

      expect(controller.deleteTask('invalid_id'), isFalse);
      expect(controller.totalTasks, 1);
    });

    test('TC212 - Search tasks by title', () {
      addSampleTasks();

      controller.setSearchQuery('Database');

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Database Revision');
    });

    test('TC213 - Perform case-insensitive task search', () {
      addSampleTasks();

      controller.setSearchQuery('  FLUTTER  ');

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Flutter Assignment');
    });

    test('TC214 - Return empty results for unmatched search', () {
      addSampleTasks();

      controller.setSearchQuery('Unknown Task');

      expect(controller.filteredTasks, isEmpty);
      expect(controller.totalTasks, 3);
    });

    test('TC215 - Filter tasks by subject', () {
      addSampleTasks();

      controller.setSubjectFilter('subject_2');

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Database Revision');

      controller.setSubjectFilter(null);

      expect(controller.filteredTasks.length, 3);
    });

    test('TC216 - Filter tasks by priority', () {
      addSampleTasks();

      controller.setPriorityFilter(TaskPriority.high);

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Flutter Assignment');

      controller.setPriorityFilter(TaskPriority.medium);

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Database Revision');

      controller.setPriorityFilter(TaskPriority.low);

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Website Design');

      controller.setPriorityFilter(null);

      expect(controller.filteredTasks.length, 3);
    });

    test('TC217 - Filter tasks by completion status', () {
      addSampleTasks();

      controller.toggleTaskCompletion(controller.tasks.last.id);

      controller.setStatusFilter(TaskStatusFilter.completed);

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Website Design');

      controller.setStatusFilter(TaskStatusFilter.pending);

      expect(controller.filteredTasks.length, 2);
      expect(
        controller.filteredTasks.every((task) => !task.isCompleted),
        isTrue,
      );

      controller.setStatusFilter(TaskStatusFilter.overdue);

      expect(controller.filteredTasks, isEmpty);

      controller.setStatusFilter(TaskStatusFilter.all);

      expect(controller.filteredTasks.length, 3);
    });

    test('TC218 - Apply combined filters', () {
      addSampleTasks();

      controller.setSearchQuery('Flutter');
      controller.setSubjectFilter('subject_1');
      controller.setPriorityFilter(TaskPriority.high);
      controller.setStatusFilter(TaskStatusFilter.pending);

      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Flutter Assignment');

      controller.setSubjectFilter('subject_2');

      expect(controller.filteredTasks, isEmpty);
    });

    test('TC219 - Clear all task filters', () {
      addSampleTasks();

      controller.setSearchQuery('Flutter');
      controller.setSubjectFilter('subject_1');
      controller.setPriorityFilter(TaskPriority.high);
      controller.setStatusFilter(TaskStatusFilter.pending);

      controller.clearFilters();

      expect(controller.searchQuery, isEmpty);
      expect(controller.selectedSubjectId, isNull);
      expect(controller.selectedPriority, isNull);
      expect(controller.selectedStatus, TaskStatusFilter.all);
      expect(controller.filteredTasks.length, 3);
    });

    test('TC220 - Sort tasks by priority score', () {
      addTestTask(
        title: 'Low Priority Task',
        deadline: now.add(const Duration(days: 20)),
        importance: TaskImportance.low,
        difficulty: TaskDifficulty.easy,
      );

      addTestTask(
        title: 'Medium Priority Task',
        deadline: now.add(const Duration(days: 5)),
        importance: TaskImportance.medium,
        difficulty: TaskDifficulty.medium,
      );

      addTestTask(title: 'High Priority Task');

      expect(controller.filteredTasks.map((task) => task.title).toList(), [
        'High Priority Task',
        'Medium Priority Task',
        'Low Priority Task',
      ]);
    });

    test('TC221 - Sort equal-priority tasks by deadline', () {
      addTestTask(
        title: 'Later Task',
        deadline: now.add(const Duration(hours: 18)),
      );

      addTestTask(
        title: 'Earlier Task',
        deadline: now.add(const Duration(hours: 6)),
      );

      expect(
        controller.getPriorityScore(controller.tasks[0]),
        controller.getPriorityScore(controller.tasks[1]),
      );

      expect(controller.filteredTasks.map((task) => task.title).toList(), [
        'Earlier Task',
        'Later Task',
      ]);
    });

    test('TC222 - Display completed tasks after pending tasks', () {
      addSampleTasks();

      controller.toggleTaskCompletion(controller.tasks.first.id);

      expect(controller.filteredTasks.map((task) => task.title).toList(), [
        'Database Revision',
        'Website Design',
        'Flutter Assignment',
      ]);

      expect(controller.filteredTasks.last.isCompleted, isTrue);
    });

    test('TC223 - Count tasks linked to a subject', () {
      addTestTask(subjectId: 'subject_1');

      addTestTask(title: 'Flutter Revision', subjectId: 'subject_1');

      addTestTask(title: 'Database Revision', subjectId: 'subject_2');

      controller.toggleTaskCompletion(controller.tasks.first.id);

      expect(controller.countTasksBySubject('subject_1'), 2);
      expect(controller.countTasksBySubject('subject_2'), 1);
      expect(controller.countTasksBySubject('subject_3'), 0);
    });

    test('TC224 - Identify subjects with linked tasks', () {
      addTestTask(subjectId: 'subject_1');

      final id = controller.tasks.first.id;

      expect(controller.hasTasksForSubject('subject_1'), isTrue);
      expect(controller.hasTasksForSubject('subject_2'), isFalse);

      controller.toggleTaskCompletion(id);

      expect(controller.hasTasksForSubject('subject_1'), isTrue);

      controller.deleteTask(id);

      expect(controller.hasTasksForSubject('subject_1'), isFalse);
    });

    test('TC225 - Protect subject with actual linked tasks', () {
      final subjectController = SubjectController(loadSampleData: false);

      addTearDown(subjectController.dispose);

      expect(
        subjectController.addSubject(
          name: 'Mobile Application Development',
          difficulty: SubjectDifficulty.hard,
          colorValue: 0xFF6C63FF,
        ),
        isTrue,
      );

      final subject = subjectController.subjects.first;

      expect(addTestTask(subjectId: subject.id), isTrue);

      final taskId = controller.tasks.first.id;

      expect(
        subjectController.deleteSubject(
          subject.id,
          hasLinkedTasks: controller.hasTasksForSubject,
        ),
        isFalse,
      );

      expect(subjectController.totalSubjects, 1);
      expect(controller.totalTasks, 1);

      controller.toggleTaskCompletion(taskId);

      expect(
        subjectController.deleteSubject(
          subject.id,
          hasLinkedTasks: controller.hasTasksForSubject,
        ),
        isFalse,
      );

      expect(subjectController.totalSubjects, 1);
      expect(controller.totalTasks, 1);

      expect(controller.deleteTask(taskId), isTrue);

      expect(
        subjectController.deleteSubject(
          subject.id,
          hasLinkedTasks: controller.hasTasksForSubject,
        ),
        isTrue,
      );

      expect(subjectController.totalSubjects, 0);
      expect(controller.totalTasks, 0);
    });

    test('TC226 - Notify listeners after successful operations', () {
      int notificationCount = 0;

      controller.addListener(() {
        notificationCount++;
      });

      expect(addTestTask(), isTrue);
      expect(notificationCount, 1);

      final id = controller.tasks.first.id;

      expect(updateTestTask(id: id), isTrue);
      expect(notificationCount, 2);

      expect(controller.toggleTaskCompletion(id), isTrue);
      expect(notificationCount, 3);

      expect(controller.deleteTask(id), isTrue);
      expect(notificationCount, 4);

      expect(addTestTask(title: ''), isFalse);
      expect(updateTestTask(id: 'invalid_id'), isFalse);
      expect(controller.deleteTask('invalid_id'), isFalse);
      expect(controller.toggleTaskCompletion('invalid_id'), isFalse);

      expect(notificationCount, 4);
    });

    test('TC227 - Prevent external modification of task lists', () {
      addTestTask();

      expect(() => controller.tasks.clear(), throwsUnsupportedError);

      expect(() => controller.filteredTasks.clear(), throwsUnsupportedError);

      expect(controller.totalTasks, 1);
    });
  });
}
