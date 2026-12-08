import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../models/study_preferences.dart';
import '../models/study_time_slot.dart';

class StudyPreferencesController extends ChangeNotifier {
  StudyPreferences _preferences = StudyPreferences(
    availableDays: [],
    timeSlots: [],
    updatedAt: clock.now(),
  );

  late StudyPreferences _savedPreferences;

  StudyPreferencesController() {
    _savedPreferences = _preferences;
  }

  bool _hasUnsavedChanges = false;
  int _nextId = 1;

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
    notifyListeners();
  }

  bool setDayAvailability(int weekday, bool isAvailable) {
    if (!_isValidWeekday(weekday)) {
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
    if (!_isValidWeekday(weekday)) {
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
    final validationError = validateTimeSlot(
      weekday: weekday,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
    );

    if (validationError != null) {
      return false;
    }

    final slot = StudyTimeSlot(
      id: 'slot_${_nextId++}',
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
    if (!_hasUnsavedChanges) {
      return true;
    }

    _preferences = _preferences.copyWith(updatedAt: clock.now());

    _savedPreferences = _preferences;
    _hasUnsavedChanges = false;

    notifyListeners();

    return true;
  }

  void discardChanges() {
    if (!_hasUnsavedChanges) {
      return;
    }

    _preferences = _savedPreferences;
    _hasUnsavedChanges = false;

    notifyListeners();
  }
}
