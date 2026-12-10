import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/academic_task.dart';

class AcademicTaskService {
  final FirebaseFirestore _firestore;
  final String userId;

  AcademicTaskService({required String userId, FirebaseFirestore? firestore})
    : userId = userId.trim(),
      _firestore = firestore ?? FirebaseFirestore.instance {
    if (this.userId.isEmpty || this.userId.contains('/')) {
      throw ArgumentError('Invalid user ID');
    }
  }

  CollectionReference<Map<String, dynamic>> get _tasksCollection {
    return _firestore.collection('users').doc(userId).collection('tasks');
  }

  String generateTaskId() {
    return _tasksCollection.doc().id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchTaskSnapshots() {
    return _tasksCollection.snapshots(includeMetadataChanges: true);
  }

  Stream<List<AcademicTask>> watchTasks() {
    return watchTaskSnapshots().map((snapshot) {
      final tasks = snapshot.docs
          .map(
            (document) =>
                AcademicTask.fromFirestore(document.id, document.data()),
          )
          .toList();

      tasks.sort((a, b) {
        final comparison = a.createdAt.compareTo(b.createdAt);

        if (comparison != 0) {
          return comparison;
        }

        return a.id.compareTo(b.id);
      });

      return List<AcademicTask>.unmodifiable(tasks);
    });
  }

  Future<AcademicTask?> getTaskById(String id) async {
    final document = await _tasksCollection.doc(id).get();

    final data = document.data();

    if (!document.exists || data == null) {
      return null;
    }

    return AcademicTask.fromFirestore(document.id, data);
  }

  Future<void> addTask(AcademicTask task) {
    return _tasksCollection.doc(task.id).set(task.toFirestore());
  }

  Future<void> updateTask(AcademicTask task) {
    final data = task.toFirestore();

    data.remove('isCompleted');
    data.remove('createdAt');

    return _tasksCollection.doc(task.id).update(data);
  }

  Future<void> deleteTask(String id) {
    return _tasksCollection.doc(id).delete();
  }

  Future<void> updateTaskCompletion({
    required String id,
    required bool isCompleted,
    required DateTime updatedAt,
  }) {
    return _tasksCollection.doc(id).update({
      'isCompleted': isCompleted,
      'updatedAt': Timestamp.fromDate(updatedAt),
    });
  }
}
