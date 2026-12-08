import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../models/study_session.dart';
import 'academic_task_controller.dart';

class StudySessionController extends ChangeNotifier {
  final AcademicTaskController _taskController;

  final List<StudySession> _sessions = [];

  DateTime _selectedDate = clock.now();

  int _nextId = 1;

  StudySessionController(this._taskController);

  List<StudySession> get sessions => List.unmodifiable(_sessions);

  DateTime get selectedDate => _selectedDate;

  int get totalSessions => _sessions.length;

  int get completedSessions =>
      _sessions.where((session) => session.isCompleted).length;

  int get pendingSessions =>
      _sessions.where((session) => !session.isCompleted).length;

  List<StudySession> get selectedDateSessions {
    final result = _sessions.where((session) {
      return _isSameDate(session.studyDate, _selectedDate);
    }).toList();

    result.sort((a, b) => a.startTime.compareTo(b.startTime));

    return List.unmodifiable(result);
  }

  int get selectedDateTotalSessions => selectedDateSessions.length;

  int get selectedDateCompletedSessions =>
      selectedDateSessions.where((session) => session.isCompleted).length;

  int get selectedDatePendingSessions =>
      selectedDateSessions.where((session) => !session.isCompleted).length;

  int get selectedDateTotalDuration {
    return selectedDateSessions.fold(
      0,
      (total, session) => total + session.durationInMinutes,
    );
  }

  bool _isSameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  void setSelectedDate(DateTime date) {
    if (_isSameDate(_selectedDate, date)) {
      return;
    }

    _selectedDate = _normalizeDate(date);
    notifyListeners();
  }

  void selectPreviousDate() {
    setSelectedDate(
      DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day - 1),
    );
  }

  void selectNextDate() {
    setSelectedDate(
      DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day + 1),
    );
  }

  void selectToday() {
    setSelectedDate(clock.now());
  }

  int countSessionsByTask(String taskId) {
    return _sessions.where((session) => session.taskId == taskId).length;
  }

  bool hasSessionsForTask(String taskId) {
    return countSessionsByTask(taskId) > 0;
  }

  bool hasOverlappingSession({
    required DateTime startTime,
    required DateTime endTime,
    String? excludedSessionId,
  }) {
    return _sessions.any((session) {
      if (session.id == excludedSessionId) {
        return false;
      }

      return startTime.isBefore(session.endTime) &&
          endTime.isAfter(session.startTime);
    });
  }

  String? validateSession({
    required String taskId,
    required DateTime studyDate,
    required DateTime startTime,
    required DateTime endTime,
    String? excludedSessionId,
  }) {
    final task = _taskController.getTaskById(taskId);

    if (task == null) {
      return 'Please select a valid academic task.';
    }

    final existingSession = excludedSessionId == null
        ? null
        : getSessionById(excludedSessionId);

    final isNewTaskSelection =
        existingSession == null || existingSession.taskId != taskId;

    if (task.isCompleted && isNewTaskSelection) {
      return 'Cannot schedule a session for a completed task.';
    }

    if (!_isSameDate(studyDate, startTime) ||
        !_isSameDate(studyDate, endTime)) {
      return 'Start and end times must match the study date.';
    }

    if (!endTime.isAfter(startTime)) {
      return 'End time must be after start time.';
    }

    final hasChangedSchedule =
        existingSession == null ||
        !_isSameDate(existingSession.studyDate, studyDate) ||
        existingSession.startTime != startTime ||
        existingSession.endTime != endTime;

    if (hasChangedSchedule && !startTime.isAfter(clock.now())) {
      return 'Study session must start in the future.';
    }

    if (hasOverlappingSession(
      startTime: startTime,
      endTime: endTime,
      excludedSessionId: excludedSessionId,
    )) {
      return 'This study session overlaps with another session.';
    }

    return null;
  }

  bool addSession({
    required String taskId,
    required DateTime studyDate,
    required DateTime startTime,
    required DateTime endTime,
    required String notes,
  }) {
    final validationError = validateSession(
      taskId: taskId,
      studyDate: studyDate,
      startTime: startTime,
      endTime: endTime,
    );

    if (validationError != null) {
      return false;
    }

    final now = clock.now();

    final session = StudySession(
      id: 'session_${_nextId++}',
      taskId: taskId,
      studyDate: _normalizeDate(studyDate),
      startTime: startTime,
      endTime: endTime,
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
    );

    _sessions.add(session);
    notifyListeners();

    return true;
  }

  StudySession? getSessionById(String id) {
    for (final session in _sessions) {
      if (session.id == id) {
        return session;
      }
    }

    return null;
  }

  bool updateSession({
    required String id,
    required String taskId,
    required DateTime studyDate,
    required DateTime startTime,
    required DateTime endTime,
    required String notes,
  }) {
    final index = _sessions.indexWhere((session) => session.id == id);

    if (index == -1) {
      return false;
    }

    final validationError = validateSession(
      taskId: taskId,
      studyDate: studyDate,
      startTime: startTime,
      endTime: endTime,
      excludedSessionId: id,
    );

    if (validationError != null) {
      return false;
    }

    final existingSession = _sessions[index];

    _sessions[index] = existingSession.copyWith(
      taskId: taskId,
      studyDate: _normalizeDate(studyDate),
      startTime: startTime,
      endTime: endTime,
      notes: notes.trim(),
      updatedAt: clock.now(),
    );

    notifyListeners();

    return true;
  }

  bool deleteSession(String id) {
    final index = _sessions.indexWhere((session) => session.id == id);

    if (index == -1) {
      return false;
    }

    _sessions.removeAt(index);
    notifyListeners();

    return true;
  }

  bool toggleSessionCompletion(String id) {
    final index = _sessions.indexWhere((session) => session.id == id);

    if (index == -1) {
      return false;
    }

    final session = _sessions[index];

    _sessions[index] = session.copyWith(
      isCompleted: !session.isCompleted,
      updatedAt: clock.now(),
    );

    notifyListeners();

    return true;
  }
}
