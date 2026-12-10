import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartstudy/controllers/study_preferences_controller.dart';
import 'package:smartstudy/models/study_preferences.dart';
import 'package:smartstudy/models/study_time_slot.dart';
import 'package:smartstudy/services/study_preferences_service.dart';

final fixedDate = DateTime(2026, 12, 10, 10);

StudyPreferences createPreferences({List<int> days = const [1, 5]}) {
  return StudyPreferences(
    availableDays: days,
    timeSlots: const [
      StudyTimeSlot(
        id: 'slot_1',
        weekday: DateTime.monday,
        startMinutes: 540,
        endMinutes: 660,
      ),
      StudyTimeSlot(
        id: 'slot_2',
        weekday: DateTime.friday,
        startMinutes: 1080,
        endMinutes: 1200,
      ),
    ],
    updatedAt: fixedDate,
  );
}

Future<void> waitUntil(bool Function() condition) async {
  for (var attempt = 0; attempt < 300; attempt++) {
    if (condition()) {
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 10));
  }

  fail('Expected preferences state was not reached.');
}

class FailingPreferencesService extends StudyPreferencesService {
  FailingPreferencesService({required super.userId, required super.firestore});

  @override
  Future<void> savePreferences(StudyPreferences preferences) async {
    throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );
  }
}

void main() {
  late FakeFirebaseFirestore firestore;
  late StudyPreferencesService service;

  setUp(() {
    firestore = FakeFirebaseFirestore();

    service = StudyPreferencesService(
      userId: 'test_user_1',
      firestore: firestore,
    );
  });

  group('Study preferences Firestore models', () {
    test('Serializes time slot fields', () {
      const slot = StudyTimeSlot(
        id: 'slot_1',
        weekday: DateTime.monday,
        startMinutes: 540,
        endMinutes: 660,
      );

      final data = slot.toFirestore();

      expect(data['id'], 'slot_1');
      expect(data['weekday'], DateTime.monday);
      expect(data['startMinutes'], 540);
      expect(data['endMinutes'], 660);
    });

    test('Restores a time slot from Firestore', () {
      final slot = StudyTimeSlot.fromFirestore({
        'id': 'slot_1',
        'weekday': DateTime.monday,
        'startMinutes': 540,
        'endMinutes': 660,
      });

      expect(slot.id, 'slot_1');
      expect(slot.dayName, 'Monday');
      expect(slot.durationInMinutes, 120);
    });

    test('Serializes study preferences', () {
      final data = createPreferences().toFirestore();

      expect(data.length, 3);
      expect(data['availableDays'], [1, 5]);
      expect(data['timeSlots'], isA<List>());
      expect(data['timeSlots'].length, 2);
      expect(data['updatedAt'], isA<Timestamp>());
    });

    test('Restores study preferences from Firestore', () {
      final original = createPreferences();

      final restored = StudyPreferences.fromFirestore(original.toFirestore());

      expect(restored.availableDays, [1, 5]);
      expect(restored.timeSlots.length, 2);
      expect(restored.totalWeeklyStudyMinutes, 240);
      expect(restored.totalWeeklyStudyHours, 4);

      expect(restored.updatedAt.isAtSameMomentAs(original.updatedAt), true);
    });

    test('Serializes and restores empty preferences', () {
      final original = StudyPreferences(
        availableDays: [],
        timeSlots: [],
        updatedAt: fixedDate,
      );

      final restored = StudyPreferences.fromFirestore(original.toFirestore());

      expect(restored.availableDays, isEmpty);
      expect(restored.timeSlots, isEmpty);
      expect(restored.hasAvailableStudyTime, false);
    });
  });

  group('Study preferences Firestore service', () {
    test('Rejects an empty user ID', () {
      expect(
        () => StudyPreferencesService(userId: '', firestore: firestore),
        throwsArgumentError,
      );
    });

    test('Rejects an invalid user ID', () {
      expect(
        () => StudyPreferencesService(
          userId: 'invalid/user',
          firestore: firestore,
        ),
        throwsArgumentError,
      );
    });

    test('Generates unique time slot IDs', () {
      final ids = List.generate(20, (_) => service.generateTimeSlotId());

      expect(ids.toSet().length, 20);
      expect(ids.every((id) => id.isNotEmpty), true);
    });

    test('Returns null when preferences do not exist', () async {
      expect(await service.getPreferences(), isNull);
    });

    test('Saves and retrieves preferences', () async {
      await service.savePreferences(createPreferences());

      final result = await service.getPreferences();

      expect(result, isNotNull);
      expect(result!.availableDays, [1, 5]);
      expect(result.timeSlots.length, 2);
      expect(result.totalWeeklyStudyMinutes, 240);
    });

    test('Stores preferences in the correct document', () async {
      await service.savePreferences(createPreferences());

      final document = await firestore
          .collection('users')
          .doc('test_user_1')
          .collection('preferences')
          .doc('studyPreferences')
          .get();

      expect(document.exists, true);
      expect(document.data()!['availableDays'], [1, 5]);
    });

    test('Updates existing preferences', () async {
      await service.savePreferences(createPreferences());

      await service.savePreferences(createPreferences(days: [1]));

      final result = await service.getPreferences();

      expect(result!.availableDays, [1]);
      expect(result.totalActiveTimeSlots, 1);
      expect(result.totalWeeklyStudyMinutes, 120);
    });

    test('Streams saved preferences', () async {
      await service.savePreferences(createPreferences());

      final result = await service.watchPreferences().first;

      expect(result, isNotNull);
      expect(result!.availableDays, [1, 5]);
    });

    test('Separates preferences by user', () async {
      final secondService = StudyPreferencesService(
        userId: 'test_user_2',
        firestore: firestore,
      );

      await service.savePreferences(createPreferences());

      expect(await secondService.getPreferences(), isNull);

      await secondService.savePreferences(createPreferences(days: [5]));

      final first = await service.getPreferences();
      final second = await secondService.getPreferences();

      expect(first!.availableDays, [1, 5]);
      expect(second!.availableDays, [5]);
    });

    test('Saves empty preferences', () async {
      await service.savePreferences(createPreferences());

      await service.savePreferences(
        StudyPreferences(
          availableDays: [],
          timeSlots: [],
          updatedAt: fixedDate,
        ),
      );

      final result = await service.getPreferences();

      expect(result!.availableDays, isEmpty);
      expect(result.timeSlots, isEmpty);
    });
  });

  group('Study preferences backend controller', () {
    late StudyPreferencesController controller;

    setUp(() async {
      controller = StudyPreferencesController(service: service);

      await waitUntil(
        () => controller.hasReceivedSnapshot && !controller.isLoading,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    test('Initializes the backend connection', () {
      expect(controller.isBackendConnected, true);
      expect(controller.hasReceivedSnapshot, true);
      expect(controller.isLoading, false);
      expect(controller.hasError, false);
      expect(controller.canModifyPreferences, true);
    });

    test('Loads externally saved preferences', () async {
      await service.savePreferences(createPreferences());

      await waitUntil(() => controller.totalAvailableDays == 2);

      expect(controller.totalWeeklyStudyMinutes, 240);
      expect(controller.hasUnsavedChanges, false);
    });

    test('Keeps unsaved changes separate from saved preferences', () async {
      expect(controller.setDayAvailability(DateTime.monday, true), true);

      expect(controller.hasUnsavedChanges, true);
      expect(controller.availableDays, [DateTime.monday]);
      expect(controller.savedPreferences.availableDays, isEmpty);
      expect(await service.getPreferences(), isNull);
    });

    test('Saves available days and time slots', () async {
      controller.setDayAvailability(DateTime.monday, true);

      expect(
        controller.addTimeSlot(
          weekday: DateTime.monday,
          startMinutes: 540,
          endMinutes: 660,
        ),
        true,
      );

      expect(controller.savePreferences(), true);

      await waitUntil(
        () =>
            !controller.hasPendingWrites &&
            controller.savedPreferences.timeSlots.length == 1,
      );

      final stored = await service.getPreferences();

      expect(stored, isNotNull);
      expect(stored!.availableDays, [DateTime.monday]);
      expect(stored.timeSlots.length, 1);
      expect(stored.totalWeeklyStudyMinutes, 120);
      expect(controller.hasUnsavedChanges, false);
    });

    test('Updates a persisted time slot', () async {
      await service.savePreferences(createPreferences());

      await waitUntil(() => controller.timeSlots.length == 2);

      expect(
        controller.updateTimeSlot(
          id: 'slot_1',
          weekday: DateTime.monday,
          startMinutes: 600,
          endMinutes: 720,
        ),
        true,
      );

      expect(controller.savePreferences(), true);

      await waitUntil(
        () =>
            !controller.hasPendingWrites &&
            controller.savedPreferences.timeSlots.first.startMinutes == 600,
      );

      final stored = await service.getPreferences();

      expect(stored!.timeSlots.first.startMinutes, 600);
      expect(stored.timeSlots.first.endMinutes, 720);
    });

    test('Deletes a persisted time slot', () async {
      await service.savePreferences(createPreferences());

      await waitUntil(() => controller.timeSlots.length == 2);

      expect(controller.deleteTimeSlot('slot_1'), true);
      expect(controller.savePreferences(), true);

      await waitUntil(
        () =>
            !controller.hasPendingWrites &&
            controller.savedPreferences.timeSlots.length == 1,
      );

      final stored = await service.getPreferences();

      expect(stored!.timeSlots.length, 1);
      expect(stored.timeSlots.first.id, 'slot_2');
    });

    test('Rejects overlapping time slots', () async {
      await service.savePreferences(createPreferences());

      await waitUntil(() => controller.timeSlots.length == 2);

      expect(
        controller.addTimeSlot(
          weekday: DateTime.monday,
          startMinutes: 600,
          endMinutes: 720,
        ),
        false,
      );

      expect(controller.timeSlots.length, 2);
      expect(controller.hasUnsavedChanges, false);
    });

    test('Discards changes without updating Firestore', () async {
      await service.savePreferences(createPreferences());

      await waitUntil(() => controller.timeSlots.length == 2);

      controller.setDayAvailability(DateTime.monday, false);

      expect(controller.hasUnsavedChanges, true);

      controller.discardChanges();

      expect(controller.hasUnsavedChanges, false);
      expect(controller.availableDays, [1, 5]);

      final stored = await service.getPreferences();

      expect(stored!.availableDays, [1, 5]);
    });

    test('Reloads saved preferences in a new controller', () async {
      await service.savePreferences(createPreferences());

      final newController = StudyPreferencesController(service: service);

      addTearDown(newController.dispose);

      await waitUntil(
        () => newController.hasReceivedSnapshot && !newController.isLoading,
      );

      expect(newController.availableDays, [1, 5]);
      expect(newController.timeSlots.length, 2);
      expect(newController.totalWeeklyStudyMinutes, 240);
    });

    test('Preserves an unsaved draft during a remote update', () async {
      await service.savePreferences(createPreferences());

      await waitUntil(() => controller.totalAvailableDays == 2);

      controller.setDayAvailability(DateTime.tuesday, true);

      await service.savePreferences(createPreferences(days: [5]));

      await waitUntil(
        () => controller.savedPreferences.availableDays.length == 1,
      );

      expect(controller.availableDays, [1, 2, 5]);
      expect(controller.savedPreferences.availableDays, [5]);
      expect(controller.hasUnsavedChanges, true);

      controller.discardChanges();

      expect(controller.availableDays, [5]);
      expect(controller.hasUnsavedChanges, false);
    });

    test('Handles failed database writes', () async {
      final failingService = FailingPreferencesService(
        userId: 'test_user_1',
        firestore: firestore,
      );

      final failingController = StudyPreferencesController(
        service: failingService,
      );

      addTearDown(failingController.dispose);

      await waitUntil(
        () =>
            failingController.hasReceivedSnapshot &&
            !failingController.isLoading,
      );

      failingController.setDayAvailability(DateTime.monday, true);

      expect(failingController.savePreferences(), true);

      await waitUntil(
        () => failingController.hasError && !failingController.hasPendingWrites,
      );

      expect(
        failingController.errorMessage,
        'You do not have permission to access study preferences.',
      );

      expect(failingController.hasUnsavedChanges, true);
      expect(failingController.availableDays, [DateTime.monday]);
      expect(await service.getPreferences(), isNull);
    });

    test('Recovers the loading state after retry', () async {
      await controller.retryLoading();

      await waitUntil(
        () => controller.hasReceivedSnapshot && !controller.isLoading,
      );

      expect(controller.hasError, false);
      expect(controller.canModifyPreferences, true);
    });
  });
}
