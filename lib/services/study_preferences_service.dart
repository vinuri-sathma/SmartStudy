import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study_preferences.dart';

class StudyPreferencesService {
  final FirebaseFirestore _firestore;
  final String userId;

  StudyPreferencesService({
    required String userId,
    FirebaseFirestore? firestore,
  }) : userId = userId.trim(),
       _firestore = firestore ?? FirebaseFirestore.instance {
    if (this.userId.isEmpty || this.userId.contains('/')) {
      throw ArgumentError('Invalid user ID');
    }
  }

  DocumentReference<Map<String, dynamic>> get _preferencesDocument {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('preferences')
        .doc('studyPreferences');
  }

  String generateTimeSlotId() {
    return _preferencesDocument.collection('slotIds').doc().id;
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchPreferencesSnapshots() {
    return _preferencesDocument.snapshots(includeMetadataChanges: true);
  }

  Stream<StudyPreferences?> watchPreferences() {
    return watchPreferencesSnapshots().map((snapshot) {
      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        return null;
      }

      return StudyPreferences.fromFirestore(data);
    });
  }

  Future<StudyPreferences?> getPreferences() async {
    final document = await _preferencesDocument.get();
    final data = document.data();

    if (!document.exists || data == null) {
      return null;
    }

    return StudyPreferences.fromFirestore(data);
  }

  Future<void> savePreferences(StudyPreferences preferences) {
    return _preferencesDocument.set(preferences.toFirestore());
  }
}
