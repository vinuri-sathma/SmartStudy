import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/models/study_preferences.dart';
import 'package:smartstudy/models/study_time_slot.dart';

void main() {
  late StudyPreferences preferences;
  late DateTime updatedAt;

  const mondayMorning = StudyTimeSlot(
    id: 'slot_1',
    weekday: DateTime.monday,
    startMinutes: 540,
    endMinutes: 660,
  );

  const mondayAfternoon = StudyTimeSlot(
    id: 'slot_2',
    weekday: DateTime.monday,
    startMinutes: 840,
    endMinutes: 900,
  );

  const wednesdayMorning = StudyTimeSlot(
    id: 'slot_3',
    weekday: DateTime.wednesday,
    startMinutes: 540,
    endMinutes: 660,
  );

  const fridayEvening = StudyTimeSlot(
    id: 'slot_4',
    weekday: DateTime.friday,
    startMinutes: 1080,
    endMinutes: 1230,
  );

  setUp(() {
    updatedAt = DateTime(2026, 12, 9, 10);

    preferences = StudyPreferences(
      availableDays: [DateTime.monday, DateTime.wednesday],
      timeSlots: [
        fridayEvening,
        mondayAfternoon,
        wednesdayMorning,
        mondayMorning,
      ],
      updatedAt: updatedAt,
    );
  });

  group('StudyPreferences Model Tests', () {
    test('TC541 - Creates study preferences correctly', () {
      expect(preferences.availableDays.length, 2);
      expect(preferences.timeSlots.length, 4);
      expect(preferences.updatedAt, updatedAt);
    });

    test('TC542 - Identifies available study days', () {
      expect(preferences.isDayAvailable(DateTime.monday), isTrue);

      expect(preferences.isDayAvailable(DateTime.wednesday), isTrue);
    });

    test('TC543 - Identifies unavailable study days', () {
      expect(preferences.isDayAvailable(DateTime.friday), isFalse);

      expect(preferences.isDayAvailable(DateTime.sunday), isFalse);
    });

    test('TC544 - Returns time slots for a specific day', () {
      final slots = preferences.getTimeSlotsForDay(DateTime.monday);

      expect(slots.length, 2);
      expect(slots.every((slot) => slot.weekday == DateTime.monday), isTrue);
    });

    test('TC545 - Sorts daily time slots by start time', () {
      final slots = preferences.getTimeSlotsForDay(DateTime.monday);

      expect(slots.first.id, 'slot_1');
      expect(slots.last.id, 'slot_2');
    });

    test('TC546 - Returns empty list for day without slots', () {
      final slots = preferences.getTimeSlotsForDay(DateTime.sunday);

      expect(slots, isEmpty);
    });

    test('TC547 - Retains slots belonging to disabled days', () {
      final slots = preferences.getTimeSlotsForDay(DateTime.friday);

      expect(slots.length, 1);
      expect(slots.first.id, 'slot_4');
    });

    test('TC548 - Returns only active time slots', () {
      expect(preferences.activeTimeSlots.length, 3);

      expect(
        preferences.activeTimeSlots.any(
          (slot) => slot.weekday == DateTime.friday,
        ),
        isFalse,
      );
    });

    test('TC549 - Sorts active slots by weekday and start time', () {
      final slotIds = preferences.activeTimeSlots
          .map((slot) => slot.id)
          .toList();

      expect(slotIds, ['slot_1', 'slot_2', 'slot_3']);
    });

    test('TC550 - Calculates total available days', () {
      expect(preferences.totalAvailableDays, 2);
    });

    test('TC551 - Calculates total active time slots', () {
      expect(preferences.totalActiveTimeSlots, 3);
    });

    test('TC552 - Calculates weekly study minutes', () {
      expect(preferences.totalWeeklyStudyMinutes, 300);
    });

    test('TC553 - Calculates weekly study hours', () {
      expect(preferences.totalWeeklyStudyHours, 5.0);
    });

    test('TC554 - Calculates fractional weekly study hours', () {
      final updatedPreferences = preferences.copyWith(
        availableDays: [DateTime.monday, DateTime.wednesday, DateTime.friday],
      );

      expect(updatedPreferences.totalWeeklyStudyMinutes, 450);

      expect(updatedPreferences.totalWeeklyStudyHours, 7.5);
    });

    test('TC555 - Identifies available study time', () {
      expect(preferences.hasAvailableStudyTime, isTrue);
    });

    test('TC556 - Handles empty study preferences', () {
      final emptyPreferences = StudyPreferences(
        availableDays: [],
        timeSlots: [],
        updatedAt: updatedAt,
      );

      expect(emptyPreferences.totalAvailableDays, 0);
      expect(emptyPreferences.totalActiveTimeSlots, 0);
      expect(emptyPreferences.totalWeeklyStudyMinutes, 0);
      expect(emptyPreferences.totalWeeklyStudyHours, 0.0);
      expect(emptyPreferences.hasAvailableStudyTime, isFalse);
    });

    test('TC557 - Handles enabled days without time slots', () {
      final updatedPreferences = preferences.copyWith(timeSlots: []);

      expect(updatedPreferences.totalAvailableDays, 2);
      expect(updatedPreferences.totalActiveTimeSlots, 0);
      expect(updatedPreferences.totalWeeklyStudyMinutes, 0);
      expect(updatedPreferences.hasAvailableStudyTime, isFalse);
    });

    test('TC558 - Excludes all slots when days are disabled', () {
      final updatedPreferences = preferences.copyWith(availableDays: []);

      expect(updatedPreferences.timeSlots.length, 4);
      expect(updatedPreferences.activeTimeSlots, isEmpty);
      expect(updatedPreferences.totalWeeklyStudyMinutes, 0);
      expect(updatedPreferences.hasAvailableStudyTime, isFalse);
    });

    test('TC559 - copyWith updates available days', () {
      final updatedPreferences = preferences.copyWith(
        availableDays: [DateTime.friday],
      );

      expect(updatedPreferences.availableDays, [DateTime.friday]);

      expect(updatedPreferences.timeSlots.length, 4);
      expect(updatedPreferences.totalWeeklyStudyMinutes, 150);
    });

    test('TC560 - copyWith updates time slots', () {
      final updatedPreferences = preferences.copyWith(
        timeSlots: [mondayMorning],
      );

      expect(updatedPreferences.timeSlots.length, 1);
      expect(updatedPreferences.totalWeeklyStudyMinutes, 120);
      expect(updatedPreferences.availableDays.length, 2);
    });

    test('TC561 - copyWith updates timestamp', () {
      final newTimestamp = DateTime(2026, 12, 10, 12);

      final updatedPreferences = preferences.copyWith(updatedAt: newTimestamp);

      expect(updatedPreferences.updatedAt, newTimestamp);
      expect(preferences.updatedAt, updatedAt);
    });

    test('TC562 - copyWith retains unchanged values', () {
      final copiedPreferences = preferences.copyWith();

      expect(copiedPreferences.availableDays, preferences.availableDays);

      expect(copiedPreferences.timeSlots, preferences.timeSlots);

      expect(copiedPreferences.updatedAt, preferences.updatedAt);
    });

    test('TC563 - Original preferences remain unchanged', () {
      final updatedPreferences = preferences.copyWith(
        availableDays: [DateTime.friday],
        timeSlots: [fridayEvening],
      );

      expect(updatedPreferences.totalAvailableDays, 1);
      expect(updatedPreferences.timeSlots.length, 1);

      expect(preferences.totalAvailableDays, 2);
      expect(preferences.timeSlots.length, 4);
      expect(preferences.totalWeeklyStudyMinutes, 300);
    });

    test('TC564 - Available days list is immutable', () {
      expect(
        () => preferences.availableDays.add(DateTime.sunday),
        throwsUnsupportedError,
      );
    });

    test('TC565 - Time slots list is immutable', () {
      expect(() => preferences.timeSlots.clear(), throwsUnsupportedError);
    });

    test('TC566 - Active time slots list is immutable', () {
      expect(() => preferences.activeTimeSlots.clear(), throwsUnsupportedError);
    });

    test('TC567 - Daily time slots list is immutable', () {
      final slots = preferences.getTimeSlotsForDay(DateTime.monday);

      expect(() => slots.clear(), throwsUnsupportedError);
    });

    test('TC568 - Constructor protects original input lists', () {
      final days = [DateTime.monday];
      final slots = [mondayMorning];

      final newPreferences = StudyPreferences(
        availableDays: days,
        timeSlots: slots,
        updatedAt: updatedAt,
      );

      days.clear();
      slots.clear();

      expect(newPreferences.availableDays.length, 1);
      expect(newPreferences.timeSlots.length, 1);
      expect(newPreferences.totalWeeklyStudyMinutes, 120);
    });
  });
}
