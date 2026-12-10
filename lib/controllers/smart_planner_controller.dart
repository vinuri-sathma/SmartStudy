import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/study_schedule_generator.dart';
import '../models/academic_task.dart';
import '../models/study_plan_result.dart';
import '../models/study_preferences.dart';
import '../models/study_session.dart';
import 'academic_task_controller.dart';
import 'study_preferences_controller.dart';
import 'study_session_controller.dart';

class SmartPlannerController extends ChangeNotifier {
  final AcademicTaskController _taskController;
  final StudySessionController _sessionController;
  final StudyPreferencesController _preferencesController;

  late DateTime _startDate;
  late DateTime _endDate;

  StudyPlanResult? _generatedPlan;

  List<AcademicTask>? _taskSnapshot;
  List<StudySession>? _sessionSnapshot;
  StudyPreferences? _preferencesSnapshot;

  String? _errorMessage;
  String? _successMessage;

  bool _isGenerating = false;
  bool _isSaving = false;

  int _lastSavedSessionCount = 0;

  SmartPlannerController(
    this._taskController,
    this._sessionController,
    this._preferencesController,
  ) {
    _initializePlanningPeriod();

    _taskController.addListener(_handleDependencyChange);
    _sessionController.addListener(_handleDependencyChange);
    _preferencesController.addListener(_handleDependencyChange);
  }

  DateTime get startDate => _startDate;

  DateTime get endDate => _endDate;

  StudyPlanResult? get generatedPlan => _generatedPlan;

  String? get errorMessage => _errorMessage;

  String? get successMessage => _successMessage;

  bool get isGenerating => _isGenerating;

  bool get isSaving => _isSaving;

  bool get isBusy => _isGenerating || _isSaving;

  bool get hasGeneratedPlan => _generatedPlan != null;

  bool get hasError => _errorMessage != null;

  bool get hasSuccessMessage => _successMessage != null;

  int get lastSavedSessionCount => _lastSavedSessionCount;

  bool get hasGeneratedSessions =>
      _generatedPlan?.hasGeneratedSessions ?? false;

  bool get hasUnscheduledTasks => _generatedPlan?.hasUnscheduledTasks ?? false;

  int get totalPendingTasks => _taskController.pendingTasks;

  int get totalOverdueTasks => _taskController.overdueTasks;

  int get totalExistingSessions => _sessionController.totalSessions;

  int get totalAvailableDays =>
      _preferencesController.savedPreferences.totalAvailableDays;

  int get totalActiveTimeSlots =>
      _preferencesController.savedPreferences.totalActiveTimeSlots;

  int get totalWeeklyStudyMinutes =>
      _preferencesController.savedPreferences.totalWeeklyStudyMinutes;

  double get totalWeeklyStudyHours =>
      _preferencesController.savedPreferences.totalWeeklyStudyHours;

  bool get hasAvailableStudyTime =>
      _preferencesController.savedPreferences.hasAvailableStudyTime;

  bool get hasUnsavedPreferences => _preferencesController.hasUnsavedChanges;

  int get planningDays {
    final start = DateTime.utc(
      _startDate.year,
      _startDate.month,
      _startDate.day,
    );

    final end = DateTime.utc(_endDate.year, _endDate.month, _endDate.day);

    return end.difference(start).inDays + 1;
  }

  bool get isAcademicDataReady =>
      (!_taskController.isBackendConnected ||
          (!_taskController.isLoading &&
              _taskController.hasReceivedSnapshot &&
              !_taskController.hasError)) &&
      _sessionController.canModifySessions &&
      _preferencesController.canModifyPreferences &&
      !_preferencesController.hasPendingWrites;

  bool get canGenerate =>
      isAcademicDataReady &&
      !isBusy &&
      totalPendingTasks > 0 &&
      hasAvailableStudyTime &&
      validatePlanningPeriod(startDate: _startDate, endDate: _endDate) == null;

  bool get isPlanOutdated {
    final plan = _generatedPlan;

    if (plan == null) {
      return false;
    }

    if (!listEquals(_taskSnapshot, _taskController.tasks)) {
      return true;
    }

    if (!listEquals(_sessionSnapshot, _sessionController.sessions)) {
      return true;
    }

    if (!identical(
      _preferencesSnapshot,
      _preferencesController.savedPreferences,
    )) {
      return true;
    }

    if (validatePlanningPeriod(startDate: _startDate, endDate: _endDate) !=
        null) {
      return true;
    }

    final now = clock.now();

    return plan.generatedSessions.any(
      (session) => !session.startTime.isAfter(now),
    );
  }

  bool get canSavePlan =>
      isAcademicDataReady && !isBusy && hasGeneratedSessions && !isPlanOutdated;

  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  DateTime _addDays(DateTime date, int days) {
    return DateTime(date.year, date.month, date.day + days);
  }

  void _initializePlanningPeriod() {
    _startDate = _normalizeDate(clock.now());

    _endDate = _addDays(
      _startDate,
      StudyScheduleGenerator.defaultPlanningDays - 1,
    );
  }

  void _handleDependencyChange() {
    if (!isBusy) {
      notifyListeners();
    }
  }

  void _captureSnapshots() {
    _taskSnapshot = List<AcademicTask>.of(_taskController.tasks);

    _sessionSnapshot = List<StudySession>.of(_sessionController.sessions);

    _preferencesSnapshot = _preferencesController.savedPreferences;
  }

  void _clearPlanData() {
    _generatedPlan = null;
    _taskSnapshot = null;
    _sessionSnapshot = null;
    _preferencesSnapshot = null;
  }

  void _clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    _lastSavedSessionCount = 0;
  }

  String? validatePlanningPeriod({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final today = _normalizeDate(clock.now());

    final normalizedStart = _normalizeDate(startDate);
    final normalizedEnd = _normalizeDate(endDate);

    if (normalizedStart.isBefore(today)) {
      return 'Planning start date cannot be in the past.';
    }

    if (normalizedEnd.isBefore(normalizedStart)) {
      return 'End date cannot be before start date.';
    }

    final maximumEndDate = _addDays(
      normalizedStart,
      StudyScheduleGenerator.maximumPlanningDays - 1,
    );

    if (normalizedEnd.isAfter(maximumEndDate)) {
      return 'Planning period cannot exceed 30 days.';
    }

    return null;
  }

  bool setPlanningPeriod({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    if (isBusy) {
      return false;
    }

    final validationError = validatePlanningPeriod(
      startDate: startDate,
      endDate: endDate,
    );

    if (validationError != null) {
      _clearMessages();

      _errorMessage = validationError;

      notifyListeners();

      return false;
    }

    final normalizedStart = _normalizeDate(startDate);
    final normalizedEnd = _normalizeDate(endDate);

    if (_startDate == normalizedStart && _endDate == normalizedEnd) {
      if (_errorMessage != null) {
        _errorMessage = null;
        notifyListeners();
      }

      return true;
    }

    _startDate = normalizedStart;
    _endDate = normalizedEnd;

    _clearPlanData();
    _clearMessages();

    notifyListeners();

    return true;
  }

  bool setStartDate(DateTime date) {
    final normalizedDate = _normalizeDate(date);

    final currentPlanningDays = planningDays;

    return setPlanningPeriod(
      startDate: normalizedDate,
      endDate: _addDays(normalizedDate, currentPlanningDays - 1),
    );
  }

  bool setEndDate(DateTime date) {
    return setPlanningPeriod(startDate: _startDate, endDate: date);
  }

  bool setPlanningDays(int days) {
    if (isBusy) {
      return false;
    }

    if (days < 1 || days > StudyScheduleGenerator.maximumPlanningDays) {
      _clearMessages();

      _errorMessage = 'Please select between 1 and 30 planning days.';

      notifyListeners();

      return false;
    }

    return setPlanningPeriod(
      startDate: _startDate,
      endDate: _addDays(_startDate, days - 1),
    );
  }

  void resetPlanningPeriod() {
    if (isBusy) {
      return;
    }

    _initializePlanningPeriod();

    _clearPlanData();
    _clearMessages();

    notifyListeners();
  }

  bool generatePlan() {
    if (isBusy) {
      return false;
    }

    _clearPlanData();
    _clearMessages();

    final validationError = validatePlanningPeriod(
      startDate: _startDate,
      endDate: _endDate,
    );

    if (validationError != null) {
      _errorMessage = validationError;

      notifyListeners();

      return false;
    }

    if (!isAcademicDataReady) {
      _errorMessage =
          'Academic data or saved study preferences are not ready yet.';
      notifyListeners();
      return false;
    }

    if (totalPendingTasks == 0) {
      _errorMessage = 'Please add an incomplete academic task first.';

      notifyListeners();

      return false;
    }

    if (!hasAvailableStudyTime) {
      _errorMessage =
          'Please configure and save your available study time first.';

      notifyListeners();

      return false;
    }

    _isGenerating = true;

    notifyListeners();

    try {
      _captureSnapshots();

      _generatedPlan = StudyScheduleGenerator.generate(
        tasks: _taskSnapshot!,
        existingSessions: _sessionSnapshot!,
        preferences: _preferencesSnapshot!,
        startDate: _startDate,
        endDate: _endDate,
        now: clock.now(),
      );

      return true;
    } on ArgumentError catch (error) {
      _clearPlanData();

      _errorMessage = error.message?.toString() ?? 'Invalid planning period.';

      return false;
    } catch (error) {
      _clearPlanData();

      _errorMessage = 'Unable to generate the study plan. Please try again.';

      return false;
    } finally {
      _isGenerating = false;

      notifyListeners();
    }
  }

  bool saveGeneratedPlan() {
    if (isBusy) {
      return false;
    }

    _clearMessages();

    if (!isAcademicDataReady) {
      _errorMessage =
          'Academic data or saved study preferences are not ready yet.';
      notifyListeners();
      return false;
    }

    final plan = _generatedPlan;

    if (plan == null) {
      _errorMessage = 'Please generate a study plan first.';

      notifyListeners();

      return false;
    }

    if (!plan.hasGeneratedSessions) {
      _errorMessage = 'There are no generated sessions to save.';

      notifyListeners();

      return false;
    }

    if (isPlanOutdated) {
      _errorMessage = 'The study plan is outdated. Please generate it again.';

      notifyListeners();

      return false;
    }

    _isSaving = true;

    notifyListeners();

    try {
      if (isPlanOutdated) {
        _errorMessage = 'The study plan is outdated. Please generate it again.';

        return false;
      }

      final validationError = _sessionController.validateGeneratedSessions(
        plan.generatedSessions,
      );

      if (validationError != null) {
        _errorMessage = validationError;

        return false;
      }

      final saved = _sessionController.addGeneratedSessions(
        plan.generatedSessions,
      );

      if (!saved) {
        _errorMessage =
            'Unable to save the study plan. Please generate it again.';

        return false;
      }

      _lastSavedSessionCount = plan.totalGeneratedSessions;

      _successMessage = _sessionController.isBackendConnected
          ? '$_lastSavedSessionCount study session(s) submitted for synchronization.'
          : '$_lastSavedSessionCount study session(s) saved successfully.';

      _clearPlanData();

      return true;
    } catch (error) {
      _errorMessage = 'Unable to save the study plan. Please try again.';

      return false;
    } finally {
      _isSaving = false;

      notifyListeners();
    }
  }

  void clearGeneratedPlan() {
    if (isBusy) {
      return;
    }

    _clearPlanData();
    _clearMessages();

    notifyListeners();
  }

  void clearError() {
    if (isBusy || _errorMessage == null) {
      return;
    }

    _errorMessage = null;

    notifyListeners();
  }

  void clearSuccessMessage() {
    if (isBusy || _successMessage == null) {
      return;
    }

    _successMessage = null;
    _lastSavedSessionCount = 0;

    notifyListeners();
  }

  @override
  void dispose() {
    _taskController.removeListener(_handleDependencyChange);

    _sessionController.removeListener(_handleDependencyChange);

    _preferencesController.removeListener(_handleDependencyChange);

    super.dispose();
  }
}
