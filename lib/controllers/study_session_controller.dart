import 'dart:async';

import 'package:clock/clock.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/study_schedule_generator.dart';
import '../models/generated_study_session.dart';
import '../models/study_session.dart';
import '../services/study_session_service.dart';
import 'academic_task_controller.dart';

class StudySessionController extends ChangeNotifier {
  final AcademicTaskController _taskController;
  final StudySessionService? service;

  final List<StudySession> _sessions = [];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  DateTime _selectedDate = clock.now();

  int _nextId = 1;
  int _pendingOperations = 0;
  int _writeRevision = 0;

  Map<String, StudySession?>? _expectedLocalChanges;

  String? _errorMessage;

  bool _isLoading = false;
  bool _isFromCache = false;
  bool _hasPendingWrites = false;
  bool _hasReceivedSnapshot = false;
  bool _disposed = false;
  bool _isRetrying = false;

  StudySessionController(this._taskController, {this.service}) {
    if (service != null) {
      _subscribeToSessions();
    }
  }

  List<StudySession> get sessions => List.unmodifiable(_sessions);

  DateTime get selectedDate => _selectedDate;

  int get totalSessions => _sessions.length;

  int get completedSessions =>
      _sessions.where((session) => session.isCompleted).length;

  int get pendingSessions =>
      _sessions.where((session) => !session.isCompleted).length;

  bool get isLoading => _isLoading;

  bool get isFromCache => _isFromCache;

  bool get hasPendingWrites => _hasPendingWrites || _pendingOperations > 0;

  bool get hasReceivedSnapshot => _hasReceivedSnapshot;

  bool get isBackendConnected => service != null;

  bool get isAwaitingLocalSnapshot => _expectedLocalChanges != null;

  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  bool get isTaskDataReady {
    return !_taskController.isBackendConnected ||
        (!_taskController.isLoading &&
            _taskController.hasReceivedSnapshot &&
            !_taskController.hasError);
  }

  bool get _canModify {
    return !_disposed &&
        !_isLoading &&
        !isAwaitingLocalSnapshot &&
        (service == null || (_hasReceivedSnapshot && !hasError));
  }

  bool get canModifySessions {
    return _canModify && isTaskDataReady;
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _subscribeToSessions() {
    final sessionService = service;

    if (sessionService == null || _disposed) {
      return;
    }

    _isLoading = true;

    _subscription = sessionService.watchSessionSnapshots().listen(
      _handleSnapshot,
      onError: (Object error) {
        if (_disposed) {
          return;
        }

        _isLoading = false;
        _expectedLocalChanges = null;
        _errorMessage = _getErrorMessage(error);

        _notifySafely();
      },
    );
  }

  bool _sameSession(StudySession first, StudySession second) {
    return first.id == second.id &&
        first.taskId == second.taskId &&
        first.studyDate.isAtSameMomentAs(second.studyDate) &&
        first.startTime.isAtSameMomentAs(second.startTime) &&
        first.endTime.isAtSameMomentAs(second.endTime) &&
        first.notes == second.notes &&
        first.isCompleted == second.isCompleted &&
        first.createdAt.isAtSameMomentAs(second.createdAt) &&
        first.updatedAt.isAtSameMomentAs(second.updatedAt);
  }

  bool _matchesExpectedLocalChanges(List<StudySession> receivedSessions) {
    final expectedChanges = _expectedLocalChanges;

    if (expectedChanges == null) {
      return true;
    }

    final sessionsById = {
      for (final session in receivedSessions) session.id: session,
    };

    for (final entry in expectedChanges.entries) {
      final expectedSession = entry.value;
      final receivedSession = sessionsById[entry.key];

      if (expectedSession == null) {
        if (receivedSession != null) {
          return false;
        }
      } else {
        if (receivedSession == null ||
            !_sameSession(expectedSession, receivedSession)) {
          return false;
        }
      }
    }

    return true;
  }

  void _handleSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    if (_disposed) {
      return;
    }

    try {
      final existingSessionsById = {
        for (final session in _sessions) session.id: session,
      };

      final updatedSessions = snapshot.docs.map((document) {
        final receivedSession = StudySession.fromFirestore(
          document.id,
          document.data(),
        );

        final existingSession = existingSessionsById[receivedSession.id];

        if (existingSession != null &&
            _sameSession(existingSession, receivedSession)) {
          return existingSession;
        }

        return receivedSession;
      }).toList();

      updatedSessions.sort((a, b) {
        final comparison = a.startTime.compareTo(b.startTime);

        if (comparison != 0) {
          return comparison;
        }

        return a.id.compareTo(b.id);
      });

      _sessions
        ..clear()
        ..addAll(updatedSessions);

      _isFromCache = snapshot.metadata.isFromCache;
      _hasPendingWrites = snapshot.metadata.hasPendingWrites;
      _hasReceivedSnapshot = true;
      _isLoading = false;

      if (_matchesExpectedLocalChanges(updatedSessions)) {
        _expectedLocalChanges = null;
      }

      _notifySafely();
    } catch (error) {
      _isLoading = false;
      _expectedLocalChanges = null;
      _errorMessage = _getErrorMessage(error);

      _notifySafely();
    }
  }

  Future<void> retryLoading() async {
    if (service == null || _disposed || _isRetrying) {
      return;
    }

    _isRetrying = true;
    _isLoading = true;

    _notifySafely();

    try {
      await _subscription?.cancel();

      if (_disposed) {
        return;
      }

      _errorMessage = null;

      _subscribeToSessions();
    } catch (error) {
      if (!_disposed) {
        _isLoading = false;
        _errorMessage = _getErrorMessage(error);
      }
    } finally {
      _isRetrying = false;

      _notifySafely();
    }
  }

  void clearError() {
    if (_errorMessage == null) {
      return;
    }

    _errorMessage = null;

    _notifySafely();
  }

  List<StudySession> get selectedDateSessions {
    final result = _sessions.where((session) {
      return _isSameDate(session.studyDate, _selectedDate);
    }).toList();

    result.sort((a, b) {
      final comparison = a.startTime.compareTo(b.startTime);

      if (comparison != 0) {
        return comparison;
      }

      return a.id.compareTo(b.id);
    });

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

    _notifySafely();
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
    if (isAwaitingLocalSnapshot) {
      return 'Please wait for the previous local change.';
    }

    if (!_canModify) {
      return 'Study session data is not available yet.';
    }

    if (!isTaskDataReady) {
      return 'Academic task data is not available yet.';
    }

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
        !existingSession.startTime.isAtSameMomentAs(startTime) ||
        !existingSession.endTime.isAtSameMomentAs(endTime);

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
    if (!canModifySessions) {
      return false;
    }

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
      id: service?.generateSessionId() ?? 'session_${_nextId++}',
      taskId: taskId,
      studyDate: _normalizeDate(studyDate),
      startTime: startTime,
      endTime: endTime,
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
    );

    _errorMessage = null;

    final sessionService = service;

    if (sessionService == null) {
      _sessions.add(session);

      _notifySafely();
    } else {
      _executeWrite(() => sessionService.addSession(session), {
        session.id: session,
      });
    }

    return true;
  }

  String? validateGeneratedSessions(
    List<GeneratedStudySession> generatedSessions,
  ) {
    if (isAwaitingLocalSnapshot) {
      return 'Please wait for the previous local change.';
    }

    if (!_canModify) {
      return 'Study session data is not available yet.';
    }

    if (!isTaskDataReady) {
      return 'Academic task data is not available yet.';
    }

    if (generatedSessions.isEmpty) {
      return 'There are no generated sessions to save.';
    }

    if (service != null &&
        generatedSessions.length > StudySessionService.maxBatchSize) {
      return 'Too many generated sessions. Select a shorter planning period.';
    }

    final now = clock.now();

    final sortedSessions = List<GeneratedStudySession>.of(generatedSessions);

    sortedSessions.sort((a, b) => a.startTime.compareTo(b.startTime));

    final allocatedMinutesByTask = <String, int>{};

    for (var i = 0; i < sortedSessions.length; i++) {
      final session = sortedSessions[i];

      final task = _taskController.getTaskById(session.taskId);

      if (task == null) {
        return 'An academic task no longer exists. Generate the plan again.';
      }

      if (task.isCompleted) {
        return 'A task has already been completed. Generate the plan again.';
      }

      if (task.title != session.taskTitle ||
          task.subjectId != session.subjectId) {
        return 'Academic task details have changed. Generate the plan again.';
      }

      if (session.durationInMinutes <= 0) {
        return 'A generated session has an invalid duration.';
      }

      if (!session.startTime.isAfter(now)) {
        return 'A generated session is no longer in the future.';
      }

      if (session.endTime.isAfter(task.deadline)) {
        return 'A generated session exceeds its task deadline.';
      }

      final validationError = validateSession(
        taskId: session.taskId,
        studyDate: session.studyDate,
        startTime: session.startTime,
        endTime: session.endTime,
      );

      if (validationError != null) {
        return validationError;
      }

      if (i > 0) {
        final previousSession = sortedSessions[i - 1];

        if (session.startTime.isBefore(previousSession.endTime)) {
          return 'Generated study sessions overlap with each other.';
        }
      }

      allocatedMinutesByTask.update(
        session.taskId,
        (minutes) => minutes + session.durationInMinutes,
        ifAbsent: () => session.durationInMinutes,
      );
    }

    for (final entry in allocatedMinutesByTask.entries) {
      final task = _taskController.getTaskById(entry.key);

      if (task == null) {
        return 'An academic task no longer exists.';
      }

      final remainingMinutes = StudyScheduleGenerator.calculateRemainingMinutes(
        task: task,
        existingSessions: _sessions,
        now: now,
      );

      if (entry.value > remainingMinutes) {
        return 'Required study time has changed. Generate the plan again.';
      }
    }

    return null;
  }

  bool addGeneratedSessions(List<GeneratedStudySession> generatedSessions) {
    if (!canModifySessions) {
      return false;
    }

    final validationError = validateGeneratedSessions(generatedSessions);

    if (validationError != null) {
      return false;
    }

    final now = clock.now();

    final sortedSessions = List<GeneratedStudySession>.of(generatedSessions);

    sortedSessions.sort((a, b) => a.startTime.compareTo(b.startTime));

    final newSessions = <StudySession>[];

    var nextId = _nextId;

    final sessionService = service;

    for (final generatedSession in sortedSessions) {
      if (!generatedSession.startTime.isAfter(now)) {
        return false;
      }

      newSessions.add(
        StudySession(
          id: sessionService?.generateSessionId() ?? 'session_${nextId++}',
          taskId: generatedSession.taskId,
          studyDate: _normalizeDate(generatedSession.studyDate),
          startTime: generatedSession.startTime,
          endTime: generatedSession.endTime,
          notes: 'Generated by Smart Study Planner',
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    _errorMessage = null;

    if (sessionService == null) {
      _sessions.addAll(newSessions);

      _nextId = nextId;

      _notifySafely();
    } else {
      _executeWrite(() => sessionService.addGeneratedSessions(newSessions), {
        for (final session in newSessions) session.id: session,
      });
    }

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
    if (!canModifySessions) {
      return false;
    }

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

    final updatedSession = existingSession.copyWith(
      taskId: taskId,
      studyDate: _normalizeDate(studyDate),
      startTime: startTime,
      endTime: endTime,
      notes: notes.trim(),
      updatedAt: clock.now(),
    );

    _errorMessage = null;

    final sessionService = service;

    if (sessionService == null) {
      _sessions[index] = updatedSession;

      _notifySafely();
    } else {
      _executeWrite(() => sessionService.updateSession(updatedSession), {
        id: updatedSession,
      });
    }

    return true;
  }

  bool deleteSession(String id) {
    if (!_canModify) {
      return false;
    }

    final index = _sessions.indexWhere((session) => session.id == id);

    if (index == -1) {
      return false;
    }

    _errorMessage = null;

    final sessionService = service;

    if (sessionService == null) {
      _sessions.removeAt(index);

      _notifySafely();
    } else {
      _executeWrite(() => sessionService.deleteSession(id), {id: null});
    }

    return true;
  }

  bool toggleSessionCompletion(String id) {
    if (!_canModify) {
      return false;
    }

    final index = _sessions.indexWhere((session) => session.id == id);

    if (index == -1) {
      return false;
    }

    final session = _sessions[index];

    final updatedSession = session.copyWith(
      isCompleted: !session.isCompleted,
      updatedAt: clock.now(),
    );

    _errorMessage = null;

    final sessionService = service;

    if (sessionService == null) {
      _sessions[index] = updatedSession;

      _notifySafely();
    } else {
      _executeWrite(
        () => sessionService.updateSessionCompletion(
          id: id,
          isCompleted: updatedSession.isCompleted,
          updatedAt: updatedSession.updatedAt,
        ),
        {id: updatedSession},
      );
    }

    return true;
  }

  void _executeWrite(
    Future<void> Function() operation,
    Map<String, StudySession?> expectedChanges,
  ) {
    final revision = ++_writeRevision;

    _expectedLocalChanges = Map<String, StudySession?>.of(expectedChanges);

    _pendingOperations++;

    _notifySafely();

    unawaited(_performWrite(operation, revision));
  }

  Future<void> _performWrite(
    Future<void> Function() operation,
    int revision,
  ) async {
    try {
      await operation();
    } catch (error) {
      if (!_disposed) {
        if (revision == _writeRevision) {
          _expectedLocalChanges = null;
        }

        _errorMessage = _getErrorMessage(error);
      }
    } finally {
      _pendingOperations--;

      _notifySafely();
    }
  }

  String _getErrorMessage(Object error) {
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' =>
          'You do not have permission to access study session data.',
        'unauthenticated' =>
          'Please sign in again to access study session data.',
        'unavailable' => 'The database is temporarily unavailable.',
        'not-found' => 'The selected study session no longer exists.',
        'deadline-exceeded' => 'The database operation timed out.',
        'resource-exhausted' => 'The database usage limit has been reached.',
        _ => 'Unable to complete the study session database operation.',
      };
    }

    return 'Unable to process study session data.';
  }

  @override
  void dispose() {
    _disposed = true;

    final subscription = _subscription;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    super.dispose();
  }
}
