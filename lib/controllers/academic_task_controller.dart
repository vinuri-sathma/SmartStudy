import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/priority_calculator.dart';
import '../models/academic_task.dart';

enum TaskStatusFilter { all, pending, completed, overdue }

class AcademicTaskController extends ChangeNotifier {
  final List<AcademicTask> _tasks = [];

  String _searchQuery = '';
  String? _selectedSubjectId;
  TaskPriority? _selectedPriority;
  TaskStatusFilter _selectedStatus = TaskStatusFilter.all;

  int _nextId = 1;

  List<AcademicTask> get tasks => List.unmodifiable(_tasks);

  String get searchQuery => _searchQuery;

  String? get selectedSubjectId => _selectedSubjectId;

  TaskPriority? get selectedPriority => _selectedPriority;

  TaskStatusFilter get selectedStatus => _selectedStatus;

  int get totalTasks => _tasks.length;

  int get completedTasks => _tasks.where((task) => task.isCompleted).length;

  int get pendingTasks => _tasks.where((task) => !task.isCompleted).length;

  int get overdueTasks => _tasks.where((task) => task.isOverdue).length;

  int countTasksBySubject(String subjectId) {
    return _tasks.where((task) => task.subjectId == subjectId).length;
  }

  bool hasTasksForSubject(String subjectId) {
    return countTasksBySubject(subjectId) > 0;
  }

  int getPriorityScore(AcademicTask task) {
    return PriorityCalculator.calculatePriorityScore(task);
  }

  TaskPriority getTaskPriority(AcademicTask task) {
    return PriorityCalculator.getPriorityLevel(getPriorityScore(task));
  }

  bool addTask({
    required String title,
    required String subjectId,
    required TaskType type,
    required String description,
    required DateTime deadline,
    required int estimatedDuration,
    required TaskImportance importance,
    required TaskDifficulty difficulty,
  }) {
    final now = clock.now();

    if (title.trim().isEmpty ||
        subjectId.trim().isEmpty ||
        estimatedDuration <= 0 ||
        !deadline.isAfter(now)) {
      return false;
    }

    final task = AcademicTask(
      id: 'task_${_nextId++}',
      title: title.trim(),
      subjectId: subjectId,
      type: type,
      description: description.trim(),
      deadline: deadline,
      estimatedDuration: estimatedDuration,
      importance: importance,
      difficulty: difficulty,
      createdAt: now,
      updatedAt: now,
    );

    _tasks.add(task);
    notifyListeners();

    return true;
  }

  AcademicTask? getTaskById(String id) {
    for (final task in _tasks) {
      if (task.id == id) {
        return task;
      }
    }

    return null;
  }

  bool updateTask({
    required String id,
    required String title,
    required String subjectId,
    required TaskType type,
    required String description,
    required DateTime deadline,
    required int estimatedDuration,
    required TaskImportance importance,
    required TaskDifficulty difficulty,
  }) {
    final index = _tasks.indexWhere((task) => task.id == id);

    if (index == -1 ||
        title.trim().isEmpty ||
        subjectId.trim().isEmpty ||
        estimatedDuration <= 0) {
      return false;
    }

    final existingTask = _tasks[index];
    final now = clock.now();

    if (deadline != existingTask.deadline && !deadline.isAfter(now)) {
      return false;
    }

    _tasks[index] = existingTask.copyWith(
      title: title.trim(),
      subjectId: subjectId,
      type: type,
      description: description.trim(),
      deadline: deadline,
      estimatedDuration: estimatedDuration,
      importance: importance,
      difficulty: difficulty,
      updatedAt: now,
    );

    notifyListeners();

    return true;
  }

  bool deleteTask(
    String id, {
    bool Function(String taskId)? hasLinkedSessions,
  }) {
    final index = _tasks.indexWhere((task) => task.id == id);

    if (index == -1) {
      return false;
    }

    if (hasLinkedSessions?.call(id) == true) {
      return false;
    }

    _tasks.removeAt(index);
    notifyListeners();

    return true;
  }

  bool toggleTaskCompletion(String id) {
    final index = _tasks.indexWhere((task) => task.id == id);

    if (index == -1) {
      return false;
    }

    final task = _tasks[index];

    _tasks[index] = task.copyWith(
      isCompleted: !task.isCompleted,
      updatedAt: clock.now(),
    );

    notifyListeners();

    return true;
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) {
      return;
    }

    _searchQuery = query;
    notifyListeners();
  }

  void setSubjectFilter(String? subjectId) {
    if (_selectedSubjectId == subjectId) {
      return;
    }

    _selectedSubjectId = subjectId;
    notifyListeners();
  }

  void setPriorityFilter(TaskPriority? priority) {
    if (_selectedPriority == priority) {
      return;
    }

    _selectedPriority = priority;
    notifyListeners();
  }

  void setStatusFilter(TaskStatusFilter status) {
    if (_selectedStatus == status) {
      return;
    }

    _selectedStatus = status;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedSubjectId = null;
    _selectedPriority = null;
    _selectedStatus = TaskStatusFilter.all;

    notifyListeners();
  }

  List<AcademicTask> get filteredTasks {
    final query = _searchQuery.trim().toLowerCase();
    final now = clock.now();

    final result = _tasks.where((task) {
      final matchesSearch =
          query.isEmpty || task.title.toLowerCase().contains(query);

      final matchesSubject =
          _selectedSubjectId == null || task.subjectId == _selectedSubjectId;

      final score = PriorityCalculator.calculatePriorityScore(task, now: now);

      final priority = PriorityCalculator.getPriorityLevel(score);

      final matchesPriority =
          _selectedPriority == null || priority == _selectedPriority;

      final matchesStatus = switch (_selectedStatus) {
        TaskStatusFilter.all => true,
        TaskStatusFilter.pending => !task.isCompleted,
        TaskStatusFilter.completed => task.isCompleted,
        TaskStatusFilter.overdue =>
          !task.isCompleted && task.deadline.isBefore(now),
      };

      return matchesSearch &&
          matchesSubject &&
          matchesPriority &&
          matchesStatus;
    }).toList();

    result.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }

      final scoreA = PriorityCalculator.calculatePriorityScore(a, now: now);

      final scoreB = PriorityCalculator.calculatePriorityScore(b, now: now);

      final priorityComparison = scoreB.compareTo(scoreA);

      if (priorityComparison != 0) {
        return priorityComparison;
      }

      return a.deadline.compareTo(b.deadline);
    });

    return List.unmodifiable(result);
  }
}
