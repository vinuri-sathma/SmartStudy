import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/subject.dart';

class SubjectService {
  final FirebaseFirestore _firestore;
  final String userId;

  SubjectService({required this.userId, FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance {
    if (userId.trim().isEmpty || userId.contains('/')) {
      throw ArgumentError('Invalid user ID.');
    }
  }

  CollectionReference<Map<String, dynamic>> get _subjectsCollection {
    return _firestore.collection('users').doc(userId).collection('subjects');
  }

  String generateSubjectId() {
    return _subjectsCollection.doc().id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchSubjectSnapshots() {
    return _subjectsCollection.snapshots(includeMetadataChanges: true);
  }

  Stream<List<Subject>> watchSubjects() {
    return watchSubjectSnapshots().map((snapshot) {
      final subjects = snapshot.docs.map((document) {
        return Subject.fromFirestore(document.id, document.data());
      }).toList();

      subjects.sort((a, b) {
        final comparison = a.createdAt.compareTo(b.createdAt);

        if (comparison != 0) {
          return comparison;
        }

        return a.id.compareTo(b.id);
      });

      return List<Subject>.unmodifiable(subjects);
    });
  }

  Future<Subject?> getSubjectById(String subjectId) async {
    final document = await _subjectsCollection.doc(subjectId).get();

    final data = document.data();

    if (!document.exists || data == null) {
      return null;
    }

    return Subject.fromFirestore(document.id, data);
  }

  Future<void> addSubject(Subject subject) {
    return _subjectsCollection.doc(subject.id).set(subject.toFirestore());
  }

  Future<void> updateSubject(Subject subject) {
    final data = subject.toFirestore();

    data.remove('createdAt');

    return _subjectsCollection.doc(subject.id).update(data);
  }

  Future<void> deleteSubject(String subjectId) {
    return _subjectsCollection.doc(subjectId).delete();
  }
}
