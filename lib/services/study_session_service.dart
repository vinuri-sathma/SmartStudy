import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study_session.dart';

class StudySessionService {
  final FirebaseFirestore _firestore;
  final String userId;

  static const int maxBatchSize = 500;

  StudySessionService({required String userId, FirebaseFirestore? firestore})
    : userId = userId.trim(),
      _firestore = firestore ?? FirebaseFirestore.instance {
    if (this.userId.isEmpty || this.userId.contains('/')) {
      throw ArgumentError('Invalid user ID');
    }
  }

  CollectionReference<Map<String, dynamic>> get _sessionsCollection {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('studySessions');
  }

  String generateSessionId() {
    return _sessionsCollection.doc().id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchSessionSnapshots() {
    return _sessionsCollection.snapshots(includeMetadataChanges: true);
  }

  Stream<List<StudySession>> watchSessions() {
    return watchSessionSnapshots().map((snapshot) {
      final sessions = snapshot.docs.map((document) {
        return StudySession.fromFirestore(document.id, document.data());
      }).toList();

      sessions.sort((a, b) {
        final comparison = a.startTime.compareTo(b.startTime);

        if (comparison != 0) {
          return comparison;
        }

        return a.id.compareTo(b.id);
      });

      return List<StudySession>.unmodifiable(sessions);
    });
  }

  Future<StudySession?> getSessionById(String id) async {
    final document = await _sessionsCollection.doc(id).get();
    final data = document.data();

    if (!document.exists || data == null) {
      return null;
    }

    return StudySession.fromFirestore(document.id, data);
  }

  Future<void> addSession(StudySession session) {
    return _sessionsCollection.doc(session.id).set(session.toFirestore());
  }

  Future<void> updateSession(StudySession session) {
    final data = session.toFirestore();

    data.remove('isCompleted');
    data.remove('createdAt');

    return _sessionsCollection.doc(session.id).update(data);
  }

  Future<void> deleteSession(String id) {
    return _sessionsCollection.doc(id).delete();
  }

  Future<void> updateSessionCompletion({
    required String id,
    required bool isCompleted,
    required DateTime updatedAt,
  }) {
    return _sessionsCollection.doc(id).update({
      'isCompleted': isCompleted,
      'updatedAt': Timestamp.fromDate(updatedAt),
    });
  }

  Future<void> addGeneratedSessions(List<StudySession> sessions) async {
    if (sessions.isEmpty) {
      throw ArgumentError('There are no generated sessions to save.');
    }

    if (sessions.length > maxBatchSize) {
      throw ArgumentError('Too many study sessions in a single batch.');
    }

    final ids = sessions.map((session) => session.id).toSet();

    if (ids.length != sessions.length) {
      throw ArgumentError('Duplicate study session IDs are not allowed.');
    }

    final batch = _firestore.batch();

    for (final session in sessions) {
      final document = _sessionsCollection.doc(session.id);

      batch.set(document, session.toFirestore());
    }

    await batch.commit();
  }
}
