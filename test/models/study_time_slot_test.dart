import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/models/study_time_slot.dart';

void main() {
  late StudyTimeSlot slot;

  setUp(() {
    slot = const StudyTimeSlot(
      id: 'slot_1',
      weekday: DateTime.monday,
      startMinutes: 540,
      endMinutes: 660,
    );
  });

  group('StudyTimeSlot Model Tests', () {
    test('TC529 - Creates a study time slot correctly', () {
      expect(slot.id, 'slot_1');
      expect(slot.weekday, DateTime.monday);
      expect(slot.startMinutes, 540);
      expect(slot.endMinutes, 660);
    });

    test('TC530 - Calculates duration correctly', () {
      expect(slot.durationInMinutes, 120);
    });

    test('TC531 - Calculates short duration correctly', () {
      final shortSlot = slot.copyWith(startMinutes: 540, endMinutes: 555);

      expect(shortSlot.durationInMinutes, 15);
    });

    test('TC532 - Calculates duration with hours and minutes', () {
      final updatedSlot = slot.copyWith(startMinutes: 1080, endMinutes: 1230);

      expect(updatedSlot.durationInMinutes, 150);
    });

    test('TC533 - Returns correct names for all weekdays', () {
      const expectedNames = {
        DateTime.monday: 'Monday',
        DateTime.tuesday: 'Tuesday',
        DateTime.wednesday: 'Wednesday',
        DateTime.thursday: 'Thursday',
        DateTime.friday: 'Friday',
        DateTime.saturday: 'Saturday',
        DateTime.sunday: 'Sunday',
      };

      for (final entry in expectedNames.entries) {
        final updatedSlot = slot.copyWith(weekday: entry.key);

        expect(updatedSlot.dayName, entry.value);
      }
    });

    test('TC534 - Returns invalid day label for invalid weekday', () {
      final invalidSlot = slot.copyWith(weekday: 8);

      expect(invalidSlot.dayName, 'Invalid Day');
    });

    test('TC535 - copyWith updates slot ID', () {
      final updatedSlot = slot.copyWith(id: 'slot_2');

      expect(updatedSlot.id, 'slot_2');
      expect(updatedSlot.weekday, slot.weekday);
      expect(updatedSlot.startMinutes, slot.startMinutes);
      expect(updatedSlot.endMinutes, slot.endMinutes);
    });

    test('TC536 - copyWith updates weekday', () {
      final updatedSlot = slot.copyWith(weekday: DateTime.friday);

      expect(updatedSlot.weekday, DateTime.friday);
      expect(updatedSlot.dayName, 'Friday');
    });

    test('TC537 - copyWith updates start time', () {
      final updatedSlot = slot.copyWith(startMinutes: 600);

      expect(updatedSlot.startMinutes, 600);
      expect(updatedSlot.endMinutes, 660);
      expect(updatedSlot.durationInMinutes, 60);
    });

    test('TC538 - copyWith updates end time', () {
      final updatedSlot = slot.copyWith(endMinutes: 720);

      expect(updatedSlot.startMinutes, 540);
      expect(updatedSlot.endMinutes, 720);
      expect(updatedSlot.durationInMinutes, 180);
    });

    test('TC539 - copyWith retains values when no changes provided', () {
      final copiedSlot = slot.copyWith();

      expect(copiedSlot.id, slot.id);
      expect(copiedSlot.weekday, slot.weekday);
      expect(copiedSlot.startMinutes, slot.startMinutes);
      expect(copiedSlot.endMinutes, slot.endMinutes);
    });

    test('TC540 - Original slot remains unchanged after copyWith', () {
      final updatedSlot = slot.copyWith(
        id: 'slot_2',
        weekday: DateTime.sunday,
        startMinutes: 720,
        endMinutes: 840,
      );

      expect(updatedSlot.id, 'slot_2');
      expect(updatedSlot.weekday, DateTime.sunday);
      expect(updatedSlot.startMinutes, 720);
      expect(updatedSlot.endMinutes, 840);

      expect(slot.id, 'slot_1');
      expect(slot.weekday, DateTime.monday);
      expect(slot.startMinutes, 540);
      expect(slot.endMinutes, 660);
    });
  });
}
