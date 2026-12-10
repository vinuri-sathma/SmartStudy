import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartstudy/controllers/academic_task_controller.dart';
import 'package:smartstudy/controllers/study_preferences_controller.dart';
import 'package:smartstudy/controllers/study_session_controller.dart';
import 'package:smartstudy/controllers/subject_controller.dart';
import 'package:smartstudy/controllers/sync_controller.dart';
import 'package:smartstudy/models/subject.dart';
import 'package:smartstudy/services/connectivity_service.dart';

class TestConnectivityService extends ConnectivityService {
  final StreamController<NetworkStatus> _controller =
      StreamController<NetworkStatus>.broadcast(sync: true);

  NetworkStatus currentStatus = NetworkStatus.connected;

  @override
  Future<NetworkStatus> checkConnectivity() async {
    return currentStatus;
  }

  @override
  Stream<NetworkStatus> get onConnectivityChanged {
    return _controller.stream;
  }

  void changeStatus(NetworkStatus status) {
    currentStatus = status;
    _controller.add(status);
  }

  Future<void> close() async {
    await _controller.close();
  }
}

class TestSubjectController extends SubjectController {
  TestSubjectController() : super(loadSampleData: false);

  bool loading = false;
  bool receivedSnapshot = true;
  bool pendingWrites = false;
  bool cachedData = false;
  String? testError;

  List<Subject> testSubjects = [];

  @override
  bool get isLoading => loading;

  @override
  bool get hasReceivedSnapshot => receivedSnapshot;

  @override
  bool get hasPendingWrites => pendingWrites;

  @override
  bool get isFromCache => cachedData;

  @override
  bool get hasError => testError != null;

  @override
  String? get errorMessage => testError;

  @override
  List<Subject> get subjects => List<Subject>.unmodifiable(testSubjects);

  void updateState() {
    notifyListeners();
  }
}

class TestAcademicTaskController extends AcademicTaskController {
  bool loading = false;
  bool receivedSnapshot = true;
  bool pendingWrites = false;
  bool cachedData = false;
  String? testError;

  @override
  bool get isLoading => loading;

  @override
  bool get hasReceivedSnapshot => receivedSnapshot;

  @override
  bool get hasPendingWrites => pendingWrites;

  @override
  bool get isFromCache => cachedData;

  @override
  bool get hasError => testError != null;

  @override
  String? get errorMessage => testError;

  void updateState() {
    notifyListeners();
  }
}

class TestStudySessionController extends StudySessionController {
  TestStudySessionController(super.taskController);

  bool loading = false;
  bool receivedSnapshot = true;
  bool pendingWrites = false;
  bool cachedData = false;
  bool awaitingSnapshot = false;
  String? testError;

  @override
  bool get isLoading => loading;

  @override
  bool get hasReceivedSnapshot => receivedSnapshot;

  @override
  bool get hasPendingWrites => pendingWrites;

  @override
  bool get isFromCache => cachedData;

  @override
  bool get isAwaitingLocalSnapshot => awaitingSnapshot;

  @override
  bool get hasError => testError != null;

  @override
  String? get errorMessage => testError;

  void updateState() {
    notifyListeners();
  }
}

class TestStudyPreferencesController extends StudyPreferencesController {
  bool loading = false;
  bool receivedSnapshot = true;
  bool pendingWrites = false;
  bool cachedData = false;
  String? testError;

  @override
  bool get isLoading => loading;

  @override
  bool get hasReceivedSnapshot => receivedSnapshot;

  @override
  bool get hasPendingWrites => pendingWrites;

  @override
  bool get isFromCache => cachedData;

  @override
  bool get hasError => testError != null;

  @override
  String? get errorMessage => testError;

  void updateState() {
    notifyListeners();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TestSubjectController subjects;
  late TestAcademicTaskController tasks;
  late TestStudySessionController sessions;
  late TestStudyPreferencesController preferences;
  late TestConnectivityService connectivity;

  SyncController? sync;

  Subject createSubject(String id, String name) {
    final now = DateTime(2026, 12, 10);

    return Subject(
      id: id,
      name: name,
      difficulty: SubjectDifficulty.medium,
      colorValue: 0xFF6C63FF,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<SyncController> createController({bool enableFirestore = true}) async {
    final controller = SyncController(
      subjects,
      tasks,
      sessions,
      preferences,
      connectivityService: connectivity,
      enableFirestore: enableFirestore,
    );

    sync = controller;

    await controller.refreshConnectivity();

    return controller;
  }

  setUp(() {
    subjects = TestSubjectController();
    tasks = TestAcademicTaskController();
    sessions = TestStudySessionController(tasks);
    preferences = TestStudyPreferencesController();
    connectivity = TestConnectivityService();
    sync = null;
  });

  tearDown(() async {
    sync?.dispose();
    sessions.dispose();
    tasks.dispose();
    subjects.dispose();
    preferences.dispose();

    await connectivity.close();
  });

  group('SyncController', () {
    test('reports local session when backend is disabled', () async {
      final controller = await createController(enableFirestore: false);

      expect(controller.status, SyncStatus.localOnly);
      expect(controller.isBackendEnabled, isFalse);
    });

    test('reports synchronized when all data is ready', () async {
      final controller = await createController();

      expect(controller.status, SyncStatus.synchronized);
      expect(controller.isConnected, isTrue);
      expect(controller.hasReceivedAllSnapshots, isTrue);
    });

    test('reports initializing while data is loading', () async {
      subjects.loading = true;

      final controller = await createController();

      expect(controller.status, SyncStatus.initializing);
      expect(controller.isLoading, isTrue);
    });

    test('reports initializing when snapshot is missing', () async {
      tasks.receivedSnapshot = false;

      final controller = await createController();

      expect(controller.status, SyncStatus.initializing);
      expect(controller.hasReceivedAllSnapshots, isFalse);
    });

    test('reports offline without pending changes', () async {
      connectivity.currentStatus = NetworkStatus.disconnected;

      final controller = await createController();

      expect(controller.status, SyncStatus.offline);
      expect(controller.isOffline, isTrue);
    });

    test('reports pending changes while offline', () async {
      connectivity.currentStatus = NetworkStatus.disconnected;
      subjects.pendingWrites = true;

      final controller = await createController();

      expect(controller.status, SyncStatus.pending);
      expect(controller.hasPendingWrites, isTrue);
    });

    test('reports synchronizing for online pending writes', () async {
      tasks.pendingWrites = true;

      final controller = await createController();

      expect(controller.status, SyncStatus.synchronizing);
    });

    test('reports synchronizing when cached data is used', () async {
      sessions.cachedData = true;

      final controller = await createController();

      expect(controller.status, SyncStatus.synchronizing);
      expect(controller.isUsingCachedData, isTrue);
    });

    test('reports unknown network status correctly', () async {
      connectivity.currentStatus = NetworkStatus.unknown;

      final controller = await createController();

      expect(controller.isNetworkUnknown, isTrue);
      expect(controller.status, SyncStatus.synchronizing);
    });

    test('identifies all pending modules', () async {
      subjects.pendingWrites = true;
      tasks.pendingWrites = true;
      sessions.pendingWrites = true;
      preferences.pendingWrites = true;

      final controller = await createController();

      expect(
        controller.pendingModules,
        containsAll([
          'Subjects',
          'Academic Tasks',
          'Study Sessions',
          'Study Preferences',
        ]),
      );

      expect(controller.pendingModules, hasLength(4));
    });

    test('reports synchronization errors', () async {
      subjects.testError = 'Unable to load subjects';

      final controller = await createController();

      expect(controller.hasError, isTrue);
      expect(controller.status, SyncStatus.error);

      expect(
        controller.errorMessages,
        contains('Subjects: Unable to load subjects'),
      );
    });

    test('reports errors before offline status', () async {
      connectivity.currentStatus = NetworkStatus.disconnected;
      tasks.testError = 'Task synchronization failed';

      final controller = await createController();

      expect(controller.status, SyncStatus.error);
    });

    test('updates status when network disconnects', () async {
      final controller = await createController();

      connectivity.changeStatus(NetworkStatus.disconnected);

      expect(controller.status, SyncStatus.offline);
    });

    test('updates status when network reconnects', () async {
      connectivity.currentStatus = NetworkStatus.disconnected;

      final controller = await createController();

      connectivity.changeStatus(NetworkStatus.connected);

      expect(controller.status, SyncStatus.synchronized);
    });

    test('updates status after pending writes complete', () async {
      subjects.pendingWrites = true;

      final controller = await createController();

      expect(controller.status, SyncStatus.synchronizing);

      subjects.pendingWrites = false;
      subjects.updateState();

      expect(controller.status, SyncStatus.synchronized);
    });

    test('updates status after synchronization error clears', () async {
      preferences.testError = 'Save failed';

      final controller = await createController();

      expect(controller.status, SyncStatus.error);

      preferences.testError = null;
      preferences.updateState();

      expect(controller.status, SyncStatus.synchronized);
    });

    test('records last successful synchronization time', () async {
      final controller = await createController();

      expect(controller.lastSuccessfulSync, isNotNull);
    });

    test('does not record successful sync while offline', () async {
      connectivity.currentStatus = NetworkStatus.disconnected;

      final controller = await createController();

      expect(controller.lastSuccessfulSync, isNull);
    });

    test('preserves last sync time after disconnection', () async {
      final controller = await createController();

      final lastSync = controller.lastSuccessfulSync;

      connectivity.changeStatus(NetworkStatus.disconnected);

      expect(controller.lastSuccessfulSync, lastSync);
    });

    test('detects duplicate subject conflicts', () async {
      subjects.testSubjects = [
        createSubject('subject_1', 'Programming'),
        createSubject('subject_2', 'Programming'),
      ];

      final controller = await createController();

      expect(controller.hasCheckedConflicts, isTrue);
      expect(controller.hasConflicts, isTrue);
      expect(controller.conflictCount, 1);
      expect(controller.blockingConflictCount, 1);
      expect(controller.warningConflictCount, 0);
    });

    test('clears conflict after duplicate subject is renamed', () async {
      subjects.testSubjects = [
        createSubject('subject_1', 'Programming'),
        createSubject('subject_2', 'Programming'),
      ];

      final controller = await createController();

      expect(controller.hasConflicts, isTrue);

      subjects.testSubjects = [
        createSubject('subject_1', 'Programming'),
        createSubject('subject_2', 'Database'),
      ];

      subjects.updateState();

      expect(controller.hasConflicts, isFalse);
      expect(controller.conflictCount, 0);
    });

    test('finds conflicts associated with a record', () async {
      subjects.testSubjects = [
        createSubject('subject_1', 'Programming'),
        createSubject('subject_2', 'Programming'),
      ];

      final controller = await createController();

      expect(controller.getConflictsForRecord('subject_1'), hasLength(1));

      expect(controller.getConflictsForRecord('subject_2'), hasLength(1));
    });

    test('does not check conflicts while offline', () async {
      connectivity.currentStatus = NetworkStatus.disconnected;

      final controller = await createController();

      expect(controller.canCheckConflicts, isFalse);
      expect(controller.areConflictResultsCurrent, isFalse);
      expect(controller.refreshConflicts(), isFalse);
    });

    test('does not check conflicts while writes are pending', () async {
      tasks.pendingWrites = true;

      final controller = await createController();

      expect(controller.canCheckConflicts, isFalse);
      expect(controller.refreshConflicts(), isFalse);
    });

    test('does not check conflicts using cached data', () async {
      subjects.cachedData = true;

      final controller = await createController();

      expect(controller.canCheckConflicts, isFalse);
    });

    test('waits for expected local session snapshot', () async {
      sessions.awaitingSnapshot = true;

      final controller = await createController();

      expect(controller.canCheckConflicts, isFalse);

      sessions.awaitingSnapshot = false;
      sessions.updateState();

      expect(controller.canCheckConflicts, isTrue);
      expect(controller.areConflictResultsCurrent, isTrue);
    });

    test('marks previous conflict results as outdated offline', () async {
      subjects.testSubjects = [
        createSubject('subject_1', 'Programming'),
        createSubject('subject_2', 'Programming'),
      ];

      final controller = await createController();

      expect(controller.areConflictResultsCurrent, isTrue);

      connectivity.changeStatus(NetworkStatus.disconnected);

      expect(controller.areConflictResultsCurrent, isFalse);
      expect(controller.hasConflicts, isTrue);
    });

    test('allows manual conflict refresh when ready', () async {
      final controller = await createController();

      expect(controller.refreshConflicts(), isTrue);
      expect(controller.areConflictResultsCurrent, isTrue);
    });

    test('notifies listeners when module state changes', () async {
      final controller = await createController();

      int notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      subjects.pendingWrites = true;
      subjects.updateState();

      expect(notifications, greaterThan(0));
    });

    test('ignores updates after controller disposal', () async {
      final controller = await createController();

      int notifications = 0;

      controller.addListener(() {
        notifications++;
      });

      controller.dispose();
      sync = null;

      subjects.updateState();

      connectivity.changeStatus(NetworkStatus.disconnected);

      expect(notifications, 0);
    });
  });
}
