import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/controllers/study_preferences_controller.dart';

void main() {
  late StudyPreferencesController controller;

  setUp(() {
    controller = StudyPreferencesController();
  });

  tearDown(() {
    controller.dispose();
  });

  bool addSlot({
    int weekday = DateTime.monday,
    int start = 540,
    int end = 660,
  }) {
    return controller.addTimeSlot(
      weekday: weekday,
      startMinutes: start,
      endMinutes: end,
    );
  }

  group('Initial State Tests', () {
    test('TC569 - Initializes empty preferences', () {
      expect(controller.availableDays, isEmpty);
      expect(controller.timeSlots, isEmpty);
      expect(controller.activeTimeSlots, isEmpty);
    });

    test('TC570 - Initializes summary values correctly', () {
      expect(controller.totalAvailableDays, 0);
      expect(controller.totalActiveTimeSlots, 0);
      expect(controller.totalWeeklyStudyMinutes, 0);
      expect(controller.totalWeeklyStudyHours, 0.0);
    });

    test('TC571 - Initializes without unsaved changes', () {
      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.hasAvailableStudyTime, isFalse);
    });

    test('TC572 - Initializes saved preferences correctly', () {
      expect(controller.savedPreferences.availableDays, isEmpty);
      expect(controller.savedPreferences.timeSlots, isEmpty);
    });
  });

  group('Available Study Days Tests', () {
    test('TC573 - Enables a valid study day', () {
      expect(controller.setDayAvailability(DateTime.monday, true), isTrue);

      expect(controller.isDayAvailable(DateTime.monday), isTrue);
      expect(controller.totalAvailableDays, 1);
    });

    test('TC574 - Enables multiple study days', () {
      controller.setDayAvailability(DateTime.monday, true);
      controller.setDayAvailability(DateTime.wednesday, true);
      controller.setDayAvailability(DateTime.friday, true);

      expect(controller.totalAvailableDays, 3);
    });

    test('TC575 - Disables a selected study day', () {
      controller.setDayAvailability(DateTime.monday, true);
      controller.setDayAvailability(DateTime.monday, false);

      expect(controller.isDayAvailable(DateTime.monday), isFalse);
      expect(controller.totalAvailableDays, 0);
    });

    test('TC576 - Rejects invalid weekday below range', () {
      expect(controller.setDayAvailability(0, true), isFalse);
      expect(controller.availableDays, isEmpty);
    });

    test('TC577 - Rejects invalid weekday above range', () {
      expect(controller.setDayAvailability(8, true), isFalse);
      expect(controller.availableDays, isEmpty);
    });

    test('TC578 - Prevents duplicate available days', () {
      controller.setDayAvailability(DateTime.monday, true);
      controller.setDayAvailability(DateTime.monday, true);

      expect(controller.availableDays, [DateTime.monday]);
    });

    test('TC579 - Sorts available days correctly', () {
      controller.setDayAvailability(DateTime.friday, true);
      controller.setDayAvailability(DateTime.monday, true);
      controller.setDayAvailability(DateTime.wednesday, true);

      expect(controller.availableDays, [
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
      ]);
    });

    test('TC580 - Toggles unavailable day to available', () {
      controller.toggleDayAvailability(DateTime.monday);

      expect(controller.isDayAvailable(DateTime.monday), isTrue);
    });

    test('TC581 - Toggles available day to unavailable', () {
      controller.setDayAvailability(DateTime.monday, true);
      controller.toggleDayAvailability(DateTime.monday);

      expect(controller.isDayAvailable(DateTime.monday), isFalse);
    });

    test('TC582 - Rejects invalid weekday toggle', () {
      expect(controller.toggleDayAvailability(8), isFalse);
      expect(controller.availableDays, isEmpty);
    });

    test('TC583 - Marks changed preferences as unsaved', () {
      controller.setDayAvailability(DateTime.monday, true);

      expect(controller.hasUnsavedChanges, isTrue);
    });
  });

  group('Time Slot Creation and Validation Tests', () {
    setUp(() {
      controller.setDayAvailability(DateTime.monday, true);
      controller.setDayAvailability(DateTime.wednesday, true);
    });

    test('TC584 - Adds a valid time slot', () {
      expect(addSlot(), isTrue);
      expect(controller.timeSlots.length, 1);
      expect(controller.totalWeeklyStudyMinutes, 120);
    });

    test('TC585 - Generates unique time slot IDs', () {
      addSlot();
      addSlot(start: 660, end: 720);

      expect(controller.timeSlots.map((slot) => slot.id).toSet().length, 2);
    });

    test('TC586 - Rejects slots for disabled days', () {
      expect(addSlot(weekday: DateTime.friday), isFalse);
      expect(controller.timeSlots, isEmpty);
    });

    test('TC587 - Rejects invalid weekday', () {
      expect(addSlot(weekday: 8), isFalse);
      expect(controller.timeSlots, isEmpty);
    });

    test('TC588 - Rejects negative start time', () {
      expect(addSlot(start: -1), isFalse);
    });

    test('TC589 - Rejects negative end time', () {
      expect(addSlot(start: 0, end: -1), isFalse);
    });

    test('TC590 - Rejects start time outside valid range', () {
      expect(addSlot(start: 1440, end: 1500), isFalse);
    });

    test('TC591 - Rejects end time outside valid range', () {
      expect(addSlot(start: 1380, end: 1440), isFalse);
    });

    test('TC592 - Rejects equal start and end times', () {
      expect(addSlot(start: 540, end: 540), isFalse);
    });

    test('TC593 - Rejects end time before start time', () {
      expect(addSlot(start: 660, end: 540), isFalse);
    });

    test('TC594 - Accepts midnight as start time', () {
      expect(addSlot(start: 0, end: 60), isTrue);
    });

    test('TC595 - Accepts latest valid end time', () {
      expect(addSlot(start: 1380, end: 1439), isTrue);
    });

    test('TC596 - Rejects partially overlapping slots', () {
      addSlot();

      expect(addSlot(start: 600, end: 720), isFalse);
      expect(controller.timeSlots.length, 1);
    });

    test('TC597 - Rejects duplicate time ranges', () {
      addSlot();

      expect(addSlot(), isFalse);
      expect(controller.timeSlots.length, 1);
    });

    test('TC598 - Rejects containing time ranges', () {
      addSlot();

      expect(addSlot(start: 480, end: 720), isFalse);
    });

    test('TC599 - Rejects contained time ranges', () {
      addSlot();

      expect(addSlot(start: 570, end: 630), isFalse);
    });

    test('TC600 - Accepts adjacent slot after existing slot', () {
      addSlot();

      expect(addSlot(start: 660, end: 720), isTrue);
      expect(controller.timeSlots.length, 2);
    });

    test('TC601 - Accepts adjacent slot before existing slot', () {
      addSlot();

      expect(addSlot(start: 480, end: 540), isTrue);
    });

    test('TC602 - Accepts identical times on different days', () {
      addSlot();

      expect(addSlot(weekday: DateTime.wednesday), isTrue);
      expect(controller.timeSlots.length, 2);
    });

    test('TC603 - Returns existing slot by ID', () {
      addSlot();

      final slot = controller.timeSlots.first;

      expect(controller.getTimeSlotById(slot.id), slot);
    });

    test('TC604 - Returns null for unknown slot ID', () {
      expect(controller.getTimeSlotById('unknown'), isNull);
    });
  });

  group('Time Slot Update and Delete Tests', () {
    setUp(() {
      controller.setDayAvailability(DateTime.monday, true);
      controller.setDayAvailability(DateTime.wednesday, true);

      addSlot();
      addSlot(start: 660, end: 720);
    });

    test('TC605 - Updates an existing time slot', () {
      final id = controller.timeSlots.first.id;

      final result = controller.updateTimeSlot(
        id: id,
        weekday: DateTime.monday,
        startMinutes: 540,
        endMinutes: 630,
      );

      expect(result, isTrue);
      expect(controller.getTimeSlotById(id)!.endMinutes, 630);
      expect(controller.totalWeeklyStudyMinutes, 150);
    });

    test('TC606 - Excludes current slot from overlap validation', () {
      final slot = controller.timeSlots.first;

      final result = controller.updateTimeSlot(
        id: slot.id,
        weekday: slot.weekday,
        startMinutes: slot.startMinutes,
        endMinutes: slot.endMinutes,
      );

      expect(result, isTrue);
    });

    test('TC607 - Rejects update overlapping another slot', () {
      final id = controller.timeSlots.first.id;

      final result = controller.updateTimeSlot(
        id: id,
        weekday: DateTime.monday,
        startMinutes: 540,
        endMinutes: 690,
      );

      expect(result, isFalse);
      expect(controller.getTimeSlotById(id)!.endMinutes, 660);
    });

    test('TC608 - Moves slot to another enabled day', () {
      final id = controller.timeSlots.first.id;

      final result = controller.updateTimeSlot(
        id: id,
        weekday: DateTime.wednesday,
        startMinutes: 540,
        endMinutes: 660,
      );

      expect(result, isTrue);

      expect(controller.getTimeSlotById(id)!.weekday, DateTime.wednesday);
    });

    test('TC609 - Rejects update to disabled day', () {
      final id = controller.timeSlots.first.id;

      final result = controller.updateTimeSlot(
        id: id,
        weekday: DateTime.friday,
        startMinutes: 540,
        endMinutes: 660,
      );

      expect(result, isFalse);
    });

    test('TC610 - Rejects update for unknown slot ID', () {
      final result = controller.updateTimeSlot(
        id: 'unknown',
        weekday: DateTime.monday,
        startMinutes: 540,
        endMinutes: 660,
      );

      expect(result, isFalse);
    });

    test('TC611 - Rejects invalid updated time range', () {
      final id = controller.timeSlots.first.id;

      final result = controller.updateTimeSlot(
        id: id,
        weekday: DateTime.monday,
        startMinutes: 660,
        endMinutes: 540,
      );

      expect(result, isFalse);
    });

    test('TC612 - Deletes an existing time slot', () {
      final id = controller.timeSlots.first.id;

      expect(controller.deleteTimeSlot(id), isTrue);
      expect(controller.getTimeSlotById(id), isNull);
      expect(controller.timeSlots.length, 1);
    });

    test('TC613 - Rejects deletion of unknown slot', () {
      expect(controller.deleteTimeSlot('unknown'), isFalse);
      expect(controller.timeSlots.length, 2);
    });

    test('TC614 - Updates weekly duration after deletion', () {
      controller.deleteTimeSlot(controller.timeSlots.first.id);

      expect(controller.totalWeeklyStudyMinutes, 60);
    });
  });

  group('Active and Inactive Time Slot Tests', () {
    setUp(() {
      controller.setDayAvailability(DateTime.monday, true);
      controller.setDayAvailability(DateTime.wednesday, true);

      addSlot();
      addSlot(weekday: DateTime.wednesday);
    });

    test('TC615 - Retains slots when a day is disabled', () {
      controller.setDayAvailability(DateTime.monday, false);

      expect(controller.timeSlots.length, 2);
      expect(controller.activeTimeSlots.length, 1);
    });

    test('TC616 - Excludes inactive slots from weekly duration', () {
      controller.setDayAvailability(DateTime.monday, false);

      expect(controller.totalWeeklyStudyMinutes, 120);
    });

    test('TC617 - Restores slots when day is re-enabled', () {
      controller.setDayAvailability(DateTime.monday, false);
      controller.setDayAvailability(DateTime.monday, true);

      expect(controller.activeTimeSlots.length, 2);
      expect(controller.totalWeeklyStudyMinutes, 240);
    });

    test('TC618 - Allows deletion of inactive time slot', () {
      final id = controller.timeSlots.first.id;

      controller.setDayAvailability(DateTime.monday, false);

      expect(controller.deleteTimeSlot(id), isTrue);
      expect(controller.timeSlots.length, 1);
    });

    test('TC619 - Rejects editing a slot on disabled day', () {
      final id = controller.timeSlots.first.id;

      controller.setDayAvailability(DateTime.monday, false);

      final result = controller.updateTimeSlot(
        id: id,
        weekday: DateTime.monday,
        startMinutes: 540,
        endMinutes: 630,
      );

      expect(result, isFalse);
    });

    test('TC620 - Detects absence of active study time', () {
      controller.setDayAvailability(DateTime.monday, false);
      controller.setDayAvailability(DateTime.wednesday, false);

      expect(controller.hasAvailableStudyTime, isFalse);
      expect(controller.totalWeeklyStudyMinutes, 0);
      expect(controller.timeSlots.length, 2);
    });
  });

  group('Save and Discard Preferences Tests', () {
    test('TC621 - Saves preferences successfully', () {
      controller.setDayAvailability(DateTime.monday, true);
      addSlot();

      expect(controller.savePreferences(), isTrue);
      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.savedPreferences.totalWeeklyStudyMinutes, 120);
    });

    test('TC622 - Keeps saved preferences separate from changes', () {
      controller.setDayAvailability(DateTime.monday, true);
      addSlot();
      controller.savePreferences();

      controller.setDayAvailability(DateTime.wednesday, true);

      expect(controller.totalAvailableDays, 2);
      expect(controller.savedPreferences.totalAvailableDays, 1);
    });

    test('TC623 - Discards changes before first save', () {
      controller.setDayAvailability(DateTime.monday, true);
      addSlot();
      controller.discardChanges();

      expect(controller.availableDays, isEmpty);
      expect(controller.timeSlots, isEmpty);
      expect(controller.hasUnsavedChanges, isFalse);
    });

    test('TC624 - Restores previously saved preferences', () {
      controller.setDayAvailability(DateTime.monday, true);
      addSlot();
      controller.savePreferences();

      controller.setDayAvailability(DateTime.wednesday, true);
      addSlot(weekday: DateTime.wednesday);

      controller.discardChanges();

      expect(controller.availableDays, [DateTime.monday]);
      expect(controller.timeSlots.length, 1);
      expect(controller.totalWeeklyStudyMinutes, 120);
    });

    test('TC625 - Restores deleted slot after discard', () {
      controller.setDayAvailability(DateTime.monday, true);
      addSlot();
      controller.savePreferences();

      final id = controller.timeSlots.first.id;

      controller.deleteTimeSlot(id);
      controller.discardChanges();

      expect(controller.getTimeSlotById(id), isNotNull);
      expect(controller.timeSlots.length, 1);
    });

    test('TC626 - Allows saving empty preferences', () {
      controller.setDayAvailability(DateTime.monday, true);
      controller.setDayAvailability(DateTime.monday, false);

      expect(controller.savePreferences(), isTrue);
      expect(controller.hasUnsavedChanges, isFalse);
      expect(controller.savedPreferences.availableDays, isEmpty);
    });

    test('TC627 - Saves preferences without pending changes', () {
      expect(controller.savePreferences(), isTrue);
      expect(controller.hasUnsavedChanges, isFalse);
    });

    test('TC628 - Discard without changes preserves saved data', () {
      controller.setDayAvailability(DateTime.monday, true);
      addSlot();
      controller.savePreferences();

      controller.discardChanges();

      expect(controller.totalWeeklyStudyMinutes, 120);
      expect(controller.hasUnsavedChanges, isFalse);
    });
  });

  group('State Management Tests', () {
    test('TC629 - Notifies listeners after day selection', () {
      int notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      controller.setDayAvailability(DateTime.monday, true);

      expect(notifications, 1);
    });

    test('TC630 - Notifies listeners after adding slot', () {
      controller.setDayAvailability(DateTime.monday, true);

      int notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      addSlot();

      expect(notifications, 1);
    });

    test('TC631 - Does not notify for invalid slot creation', () {
      int notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      addSlot();

      expect(notifications, 0);
    });

    test('TC632 - Does not notify for unchanged day selection', () {
      controller.setDayAvailability(DateTime.monday, true);

      int notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      controller.setDayAvailability(DateTime.monday, true);

      expect(notifications, 0);
    });

    test('TC633 - Notifies listeners after saving changes', () {
      controller.setDayAvailability(DateTime.monday, true);

      int notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      controller.savePreferences();

      expect(notifications, 1);
    });

    test('TC634 - Notifies listeners after discarding changes', () {
      controller.setDayAvailability(DateTime.monday, true);

      int notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      controller.discardChanges();

      expect(notifications, 1);
    });
  });
}
