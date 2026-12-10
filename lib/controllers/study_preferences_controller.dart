import 'dart:async';

import 'package:clock/clock.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/study_preferences.dart';
import '../models/study_time_slot.dart';
import '../services/study_preferences_service.dart';

class StudyPreferencesController extends ChangeNotifier {
  final StudyPreferencesService? service;

  StudyPreferences _preferences = StudyPreferences(
    availableDays: [],
    timeSlots: [],
    updatedAt: clock.now(),
  );

  late StudyPreferences _savedPreferences;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;

  bool _hasUnsavedChanges = false;
  bool _isLoading = false;
  bool _isFromCache = false;
  bool _hasPendingWrites = false;
  bool _hasReceivedSnapshot = false;
  bool _disposed = false;
  bool _isRetrying = false;

  int _nextId = 1;
  int _pendingOperations = 0;
  int _saveRevision = 0;

  StudyPreferences? _awaitingLocalSnapshot;

  String? _errorMessage;

  StudyPreferencesController({this.service}) {
    _savedPreferences = _preferences;

    if (service != null) {
      _subscribeToPreferences();
    }
  }

  StudyPreferences get preferences => _preferences;

  StudyPreferences get savedPreferences => _savedPreferences;

  List<int> get availableDays => _preferences.availableDays;

  List<StudyTimeSlot> get timeSlots => _preferences.timeSlots;

  List<StudyTimeSlot> get activeTimeSlots => _preferences.activeTimeSlots;

  int get totalAvailableDays => _preferences.totalAvailableDays;

  int get totalActiveTimeSlots => _preferences.totalActiveTimeSlots;

  int get totalWeeklyStudyMinutes => _preferences.totalWeeklyStudyMinutes;

  double get totalWeeklyStudyHours => _preferences.totalWeeklyStudyHours;

  bool get hasAvailableStudyTime => _preferences.hasAvailableStudyTime;

  bool get hasUnsavedChanges => _hasUnsavedChanges;

  bool get isLoading => _isLoading;

  bool get isFromCache => _isFromCache;

  bool get hasPendingWrites => _hasPendingWrites || _pendingOperations > 0;

  bool get hasReceivedSnapshot => _hasReceivedSnapshot;

  bool get isBackendConnected => service != null;

  bool get isAwaitingLocalSnapshot => _awaitingLocalSnapshot != null;

  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  bool get canModifyPreferences {
    return !_disposed &&
        !_isLoading &&
        (service == null || (_hasReceivedSnapshot && !hasError));
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _subscribeToPreferences() {
    final preferencesService = service;

    if (preferencesService == null || _disposed) {
      return;
    }

    _isLoading = true;

    _subscription = preferencesService.watchPreferencesSnapshots().listen(
      _handleSnapshot,
      onError: (Object error) {
        if (_disposed) {
          return;
        }

        _isLoading = false;
        _errorMessage = _getErrorMessage(error);

        _notifySafely();
      },
    );
  }

  bool _samePreferences(StudyPreferences first, StudyPreferences second) {
    if (!first.updatedAt.isAtSameMomentAs(second.updatedAt)) {
      return false;
    }

    if (!listEquals(first.availableDays, second.availableDays)) {
      return false;
    }

    if (first.timeSlots.length != second.timeSlots.length) {
      return false;
    }

    for (var index = 0; index < first.timeSlots.length; index++) {
      final firstSlot = first.timeSlots[index];
      final secondSlot = second.timeSlots[index];

      if (firstSlot.id != secondSlot.id ||
          firstSlot.weekday != secondSlot.weekday ||
          firstSlot.startMinutes != secondSlot.startMinutes ||
          firstSlot.endMinutes != secondSlot.endMinutes) {
        return false;
      }
    }

    return true;
  }

  void _handleSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    if (_disposed) {
      return;
    }

    try {
      final data = snapshot.data();

      final StudyPreferences receivedPreferences;

      if (snapshot.exists && data != null) {
        receivedPreferences = StudyPreferences.fromFirestore(data);
      } else {
        receivedPreferences = StudyPreferences(
          availableDays: [],
          timeSlots: [],
          updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
        );
      }

      _isFromCache = snapshot.metadata.isFromCache;
      _hasPendingWrites = snapshot.metadata.hasPendingWrites;
      _hasReceivedSnapshot = true;
      _isLoading = false;

      final awaitingPreferences = _awaitingLocalSnapshot;

      if (awaitingPreferences != null) {
        if (_samePreferences(awaitingPreferences, receivedPreferences)) {
          _awaitingLocalSnapshot = null;
        } else {
          _notifySafely();
          return;
        }
      }

      if (!_samePreferences(_savedPreferences, receivedPreferences)) {
        _savedPreferences = receivedPreferences;

        if (!_hasUnsavedChanges) {
          _preferences = _savedPreferences;
        }
      }

      _notifySafely();
    } catch (error) {
      _isLoading = false;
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

      _subscribeToPreferences();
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

  bool _isValidWeekday(int weekday) {
    return weekday >= DateTime.monday && weekday <= DateTime.sunday;
  }

  bool isDayAvailable(int weekday) {
    return _preferences.isDayAvailable(weekday);
  }

  List<StudyTimeSlot> getTimeSlotsForDay(int weekday) {
    return _preferences.getTimeSlotsForDay(weekday);
  }

  void _updatePreferences(StudyPreferences preferences) {
    _preferences = preferences.copyWith(updatedAt: clock.now());

    _hasUnsavedChanges = true;

    _notifySafely();
  }

  bool setDayAvailability(int weekday, bool isAvailable) {
    if (!canModifyPreferences || !_isValidWeekday(weekday)) {
      return false;
    }

    final days = List<int>.from(_preferences.availableDays);

    final currentlyAvailable = days.contains(weekday);

    if (currentlyAvailable == isAvailable) {
      return true;
    }

    if (isAvailable) {
      days.add(weekday);
    } else {
      days.remove(weekday);
    }

    days.sort();

    _updatePreferences(_preferences.copyWith(availableDays: days));

    return true;
  }

  bool toggleDayAvailability(int weekday) {
    if (!canModifyPreferences || !_isValidWeekday(weekday)) {
      return false;
    }

    return setDayAvailability(weekday, !isDayAvailable(weekday));
  }

  StudyTimeSlot? getTimeSlotById(String id) {
    for (final slot in _preferences.timeSlots) {
      if (slot.id == id) {
        return slot;
      }
    }

    return null;
  }

  bool hasOverlappingTimeSlot({
    required int weekday,
    required int startMinutes,
    required int endMinutes,
    String? excludedSlotId,
  }) {
    return _preferences.timeSlots.any((slot) {
      if (slot.id == excludedSlotId) {
        return false;
      }

      if (slot.weekday != weekday) {
        return false;
      }

      return startMinutes < slot.endMinutes && endMinutes > slot.startMinutes;
    });
  }

  String? validateTimeSlot({
    required int weekday,
    required int startMinutes,
    required int endMinutes,
    String? excludedSlotId,
  }) {
    if (!canModifyPreferences) {
      return 'Study preferences data is not available yet.';
    }

    if (!_isValidWeekday(weekday)) {
      return 'Please select a valid study day.';
    }

    if (!isDayAvailable(weekday)) {
      return 'Please enable the selected study day first.';
    }

    if (startMinutes < 0 ||
        startMinutes >= 1440 ||
        endMinutes < 0 ||
        endMinutes >= 1440) {
      return 'Please select a valid time range.';
    }

    if (endMinutes <= startMinutes) {
      return 'End time must be after start time.';
    }

    if (hasOverlappingTimeSlot(
      weekday: weekday,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      excludedSlotId: excludedSlotId,
    )) {
      return 'This time slot overlaps with another time slot.';
    }

    return null;
  }

  bool addTimeSlot({
    required int weekday,
    required int startMinutes,
    required int endMinutes,
  }) {
    if (!canModifyPreferences) {
      return false;
    }

    final validationError = validateTimeSlot(
      weekday: weekday,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
    );

    if (validationError != null) {
      return false;
    }

    final slot = StudyTimeSlot(
      id: service?.generateTimeSlotId() ?? 'slot_${_nextId++}',
      weekday: weekday,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
    );

    final slots = [..._preferences.timeSlots, slot];

    _updatePreferences(_preferences.copyWith(timeSlots: slots));

    return true;
  }

  bool updateTimeSlot({
    required String id,
    required int weekday,
    required int startMinutes,
    required int endMinutes,
  }) {
    if (!canModifyPreferences) {
      return false;
    }

    final index = _preferences.timeSlots.indexWhere((slot) => slot.id == id);

    if (index == -1) {
      return false;
    }

    final validationError = validateTimeSlot(
      weekday: weekday,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      excludedSlotId: id,
    );

    if (validationError != null) {
      return false;
    }

    final slots = List<StudyTimeSlot>.from(_preferences.timeSlots);

    slots[index] = slots[index].copyWith(
      weekday: weekday,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
    );

    _updatePreferences(_preferences.copyWith(timeSlots: slots));

    return true;
  }

  bool deleteTimeSlot(String id) {
    if (!canModifyPreferences) {
      return false;
    }

    final index = _preferences.timeSlots.indexWhere((slot) => slot.id == id);

    if (index == -1) {
      return false;
    }

    final slots = List<StudyTimeSlot>.from(_preferences.timeSlots);

    slots.removeAt(index);

    _updatePreferences(_preferences.copyWith(timeSlots: slots));

    return true;
  }

  bool savePreferences() {
    if (!canModifyPreferences) {
      return false;
    }

    if (!_hasUnsavedChanges) {
      return true;
    }

    final previousSavedPreferences = _savedPreferences;

    final updatedPreferences = _preferences.copyWith(updatedAt: clock.now());

    final revision = ++_saveRevision;

    _preferences = updatedPreferences;
    _savedPreferences = updatedPreferences;
    _hasUnsavedChanges = false;
    _errorMessage = null;

    final preferencesService = service;

    if (preferencesService == null) {
      _notifySafely();
    } else {
      _awaitingLocalSnapshot = updatedPreferences;

      _pendingOperations++;

      _notifySafely();

      unawaited(
        _performSave(
          preferencesService,
          updatedPreferences,
          previousSavedPreferences,
          revision,
        ),
      );
    }

    return true;
  }

  Future<void> _performSave(
    StudyPreferencesService preferencesService,
    StudyPreferences submittedPreferences,
    StudyPreferences previousSavedPreferences,
    int revision,
  ) async {
    try {
      await preferencesService.savePreferences(submittedPreferences);

      if (!_disposed && revision == _saveRevision) {
        _awaitingLocalSnapshot = null;
      }
    } catch (error) {
      if (!_disposed && revision == _saveRevision) {
        _awaitingLocalSnapshot = null;

        if (_samePreferences(_savedPreferences, submittedPreferences)) {
          _savedPreferences = previousSavedPreferences;
        }

        if (!_hasUnsavedChanges) {
          _preferences = submittedPreferences;
          _hasUnsavedChanges = true;
        }

        _errorMessage = _getErrorMessage(error);
      }
    } finally {
      _pendingOperations--;

      _notifySafely();
    }
  }

  void discardChanges() {
    if (_disposed || !_hasUnsavedChanges) {
      return;
    }

    _preferences = _savedPreferences;
    _hasUnsavedChanges = false;

    _notifySafely();
  }

  String _getErrorMessage(Object error) {
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' =>
          'You do not have permission to access study preferences.',
        'unauthenticated' =>
          'Please sign in again to access study preferences.',
        'unavailable' => 'The database is temporarily unavailable.',
        'not-found' => 'The study preferences document could not be found.',
        'deadline-exceeded' => 'The database operation timed out.',
        'resource-exhausted' => 'The database usage limit has been reached.',
        _ => 'Unable to complete the study preferences database operation.',
      };
    }

    return 'Unable to process study preferences data.';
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
