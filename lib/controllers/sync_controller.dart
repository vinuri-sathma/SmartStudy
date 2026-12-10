import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/sync_conflict_detector.dart';
import '../models/sync_conflict.dart';
import '../services/connectivity_service.dart';
import 'academic_task_controller.dart';
import 'study_preferences_controller.dart';
import 'study_session_controller.dart';
import 'subject_controller.dart';

enum SyncStatus {
  initializing,
  localOnly,
  offline,
  pending,
  synchronizing,
  synchronized,
  error,
}

class SyncController extends ChangeNotifier {
  final SubjectController _subjectController;
  final AcademicTaskController _taskController;
  final StudySessionController _sessionController;
  final StudyPreferencesController _preferencesController;
  final ConnectivityService _connectivityService;
  final bool enableFirestore;

  StreamSubscription<NetworkStatus>? _connectivitySubscription;

  NetworkStatus _networkStatus = NetworkStatus.unknown;

  bool _disposed = false;
  int _networkRevision = 0;

  DateTime? _lastSuccessfulSync;

  SyncStatus? _previousStatus;

  List<SyncConflict> _conflicts = const [];

  bool _hasCheckedConflicts = false;

  SyncController(
    this._subjectController,
    this._taskController,
    this._sessionController,
    this._preferencesController, {
    ConnectivityService? connectivityService,
    this.enableFirestore = true,
  }) : _connectivityService = connectivityService ?? ConnectivityService() {
    _subjectController.addListener(_onDataChanged);
    _taskController.addListener(_onDataChanged);
    _sessionController.addListener(_onDataChanged);
    _preferencesController.addListener(_onDataChanged);

    _refreshConflicts();

    _previousStatus = status;

    if (enableFirestore) {
      _initializeConnectivity();
    }
  }

  NetworkStatus get networkStatus => _networkStatus;

  bool get isBackendEnabled => enableFirestore;

  bool get isConnected => _networkStatus == NetworkStatus.connected;

  bool get isOffline => _networkStatus == NetworkStatus.disconnected;

  bool get isNetworkUnknown => _networkStatus == NetworkStatus.unknown;

  bool get isLoading =>
      _subjectController.isLoading ||
      _taskController.isLoading ||
      _sessionController.isLoading ||
      _preferencesController.isLoading;

  bool get hasReceivedAllSnapshots =>
      _subjectController.hasReceivedSnapshot &&
      _taskController.hasReceivedSnapshot &&
      _sessionController.hasReceivedSnapshot &&
      _preferencesController.hasReceivedSnapshot;

  bool get hasPendingWrites =>
      _subjectController.hasPendingWrites ||
      _taskController.hasPendingWrites ||
      _sessionController.hasPendingWrites ||
      _preferencesController.hasPendingWrites;

  bool get isUsingCachedData =>
      _subjectController.isFromCache ||
      _taskController.isFromCache ||
      _sessionController.isFromCache ||
      _preferencesController.isFromCache;

  bool get hasError =>
      _subjectController.hasError ||
      _taskController.hasError ||
      _sessionController.hasError ||
      _preferencesController.hasError;

  DateTime? get lastSuccessfulSync => _lastSuccessfulSync;

  List<SyncConflict> get conflicts => List.unmodifiable(_conflicts);

  int get conflictCount => _conflicts.length;

  bool get hasConflicts => _conflicts.isNotEmpty;

  bool get hasCheckedConflicts => _hasCheckedConflicts;

  List<SyncConflict> get blockingConflicts => List.unmodifiable(
    _conflicts.where(
      (conflict) => conflict.type != SyncConflictType.sessionExceedsDeadline,
    ),
  );

  List<SyncConflict> get warningConflicts => List.unmodifiable(
    _conflicts.where(
      (conflict) => conflict.type == SyncConflictType.sessionExceedsDeadline,
    ),
  );

  int get blockingConflictCount => blockingConflicts.length;

  int get warningConflictCount => warningConflicts.length;

  bool get hasBlockingConflicts => blockingConflicts.isNotEmpty;

  bool get hasWarningConflicts => warningConflicts.isNotEmpty;

  bool get canCheckConflicts {
    if (!enableFirestore) {
      return true;
    }

    return !_subjectController.isLoading &&
        !_taskController.isLoading &&
        !_sessionController.isLoading &&
        _subjectController.hasReceivedSnapshot &&
        _taskController.hasReceivedSnapshot &&
        _sessionController.hasReceivedSnapshot &&
        !_subjectController.hasError &&
        !_taskController.hasError &&
        !_sessionController.hasError &&
        !_subjectController.hasPendingWrites &&
        !_taskController.hasPendingWrites &&
        !_sessionController.hasPendingWrites &&
        !_subjectController.isFromCache &&
        !_taskController.isFromCache &&
        !_sessionController.isFromCache &&
        !_sessionController.isAwaitingLocalSnapshot &&
        isConnected;
  }

  bool get areConflictResultsCurrent =>
      _hasCheckedConflicts && canCheckConflicts;

  List<SyncConflict> getConflictsByType(SyncConflictType type) {
    return List.unmodifiable(
      _conflicts.where((conflict) => conflict.type == type),
    );
  }

  List<SyncConflict> getConflictsForRecord(String recordId) {
    return List.unmodifiable(
      _conflicts.where(
        (conflict) =>
            conflict.recordId == recordId ||
            conflict.relatedRecordId == recordId,
      ),
    );
  }

  List<String> get pendingModules => List.unmodifiable([
    if (_subjectController.hasPendingWrites) 'Subjects',
    if (_taskController.hasPendingWrites) 'Academic Tasks',
    if (_sessionController.hasPendingWrites) 'Study Sessions',
    if (_preferencesController.hasPendingWrites) 'Study Preferences',
  ]);

  List<String> get errorMessages => List.unmodifiable([
    if (_subjectController.hasError)
      'Subjects: ${_subjectController.errorMessage}',
    if (_taskController.hasError)
      'Academic Tasks: ${_taskController.errorMessage}',
    if (_sessionController.hasError)
      'Study Sessions: ${_sessionController.errorMessage}',
    if (_preferencesController.hasError)
      'Study Preferences: ${_preferencesController.errorMessage}',
  ]);

  SyncStatus get status {
    if (!enableFirestore) {
      return SyncStatus.localOnly;
    }

    if (hasError) {
      return SyncStatus.error;
    }

    if (isOffline) {
      return hasPendingWrites ? SyncStatus.pending : SyncStatus.offline;
    }

    if (isLoading || !hasReceivedAllSnapshots) {
      return SyncStatus.initializing;
    }

    if (hasPendingWrites) {
      return isConnected ? SyncStatus.synchronizing : SyncStatus.pending;
    }

    if (isUsingCachedData || isNetworkUnknown) {
      return SyncStatus.synchronizing;
    }

    return SyncStatus.synchronized;
  }

  String get statusLabel {
    switch (status) {
      case SyncStatus.initializing:
        return 'Loading academic data';

      case SyncStatus.localOnly:
        return 'Local session only';

      case SyncStatus.offline:
        return 'Offline mode';

      case SyncStatus.pending:
        return 'Changes waiting to sync';

      case SyncStatus.synchronizing:
        return 'Synchronizing data';

      case SyncStatus.synchronized:
        return 'All data synchronized';

      case SyncStatus.error:
        return 'Synchronization error';
    }
  }

  String get statusDescription {
    switch (status) {
      case SyncStatus.initializing:
        return 'Loading your academic information.';

      case SyncStatus.localOnly:
        return 'Changes are stored in this session only.';

      case SyncStatus.offline:
        return 'No network connection. Cached data is available '
            'where previously loaded.';

      case SyncStatus.pending:
        return 'Local changes are waiting for synchronization.';

      case SyncStatus.synchronizing:
        return 'Waiting for confirmation from the database.';

      case SyncStatus.synchronized:
        if (hasConflicts) {
          return 'All academic data modules are synchronized, '
              'but some records require your attention.';
        }

        return 'All academic data modules are synchronized.';

      case SyncStatus.error:
        return 'Some academic data could not be synchronized.';
    }
  }

  String get conflictStatusLabel {
    if (!areConflictResultsCurrent) {
      return 'Conflict check pending';
    }

    if (hasBlockingConflicts) {
      return 'Data conflicts detected';
    }

    if (hasWarningConflicts) {
      return 'Study schedule warnings detected';
    }

    return 'No data conflicts detected';
  }

  String get conflictStatusDescription {
    if (!areConflictResultsCurrent) {
      if (isOffline) {
        return 'Conflict checking will continue when '
            'the database connection is restored.';
      }

      return 'Waiting for academic data to finish synchronizing.';
    }

    if (hasBlockingConflicts) {
      return '$blockingConflictCount data conflict(s) require '
          'your attention.';
    }

    if (hasWarningConflicts) {
      return '$warningConflictCount study schedule warning(s) '
          'are available for review.';
    }

    return 'No supported data conflicts were found '
        'in the latest academic data.';
  }

  void _refreshConflicts() {
    if (_disposed || !canCheckConflicts) {
      return;
    }

    _conflicts = SyncConflictDetector.detect(
      subjects: _subjectController.subjects,
      tasks: _taskController.tasks,
      sessions: _sessionController.sessions,
    );

    _hasCheckedConflicts = true;
  }

  bool refreshConflicts() {
    if (_disposed || !canCheckConflicts) {
      return false;
    }

    _refreshConflicts();

    notifyListeners();

    return true;
  }

  Future<void> _initializeConnectivity() async {
    try {
      _connectivitySubscription = _connectivityService.onConnectivityChanged
          .listen(
            (networkStatus) {
              if (_disposed) return;

              _networkRevision++;

              _updateNetworkStatus(networkStatus);
            },
            onError: (Object error) {
              if (_disposed) return;

              _networkRevision++;

              _updateNetworkStatus(NetworkStatus.unknown);
            },
          );

      await refreshConnectivity();
    } catch (_) {
      if (!_disposed) {
        _updateNetworkStatus(NetworkStatus.unknown);
      }
    }
  }

  Future<void> refreshConnectivity() async {
    if (_disposed || !enableFirestore) {
      return;
    }

    final revision = ++_networkRevision;

    final networkStatus = await _connectivityService.checkConnectivity();

    if (_disposed || revision != _networkRevision) {
      return;
    }

    _updateNetworkStatus(networkStatus);
  }

  void _updateNetworkStatus(NetworkStatus networkStatus) {
    if (_disposed) {
      return;
    }

    _networkStatus = networkStatus;

    _onDataChanged();
  }

  void _onDataChanged() {
    if (_disposed) {
      return;
    }

    _refreshConflicts();

    final currentStatus = status;

    if (currentStatus == SyncStatus.synchronized &&
        _previousStatus != SyncStatus.synchronized) {
      _lastSuccessfulSync = DateTime.now();
    }

    _previousStatus = currentStatus;

    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;

    _subjectController.removeListener(_onDataChanged);
    _taskController.removeListener(_onDataChanged);
    _sessionController.removeListener(_onDataChanged);
    _preferencesController.removeListener(_onDataChanged);

    final subscription = _connectivitySubscription;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    super.dispose();
  }
}
