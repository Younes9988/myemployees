import 'package:cloud_firestore/cloud_firestore.dart';

class TaskService {
  final _db = FirebaseFirestore.instance;
  final String _col = 'tasks';
  final String _comments = 'comments';

  // All tasks
  Stream<QuerySnapshot> streamTasks() {
    return _db
        .collection(_col)
        .orderBy('date')
        .snapshots();
  }

  Stream<DocumentSnapshot> streamTask(String id) {
    return _db
        .collection(_col)
        .doc(id)
        .snapshots();
  }

  // Tasks for one employee
  Stream<QuerySnapshot> streamTasksByEmployee(String employeeId) {
    return _db
        .collection(_col)
        .where('employeeId', isEqualTo: employeeId)
        .snapshots();
  }

  Future<void> addTask({
    required String title,
    required String description,
    required String employeeId,
    required String employeeName,
    required DateTime date,
  }) async {
    await _db.collection(_col).add({
      'title': title,
      'description': description,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'date': Timestamp.fromDate(date),
      'status': 'todo',
      'createdAt': Timestamp.now(),
    });
  }

  Future<void> deleteTask(String id) async {
    await _db.collection(_col).doc(id).delete();
  }

  Future<void> updateStatus(String id, String status) async {
    await _db.collection(_col).doc(id).update({
      'status': status,
    });
  }

  Stream<QuerySnapshot> streamComments(String taskId) {
    return _db
        .collection(_col)
        .doc(taskId)
        .collection(_comments)
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  Future<void> addComment({
    required String taskId,
    required String text,
    required String userId,
    required String author,
    required String role,
  }) async {
    await _db
        .collection(_col)
        .doc(taskId)
        .collection(_comments)
        .add({
          'text': text,
          'userId': userId,
          'author': author,
          'role': role,
          'createdAt': Timestamp.now(),
        });
  }

  Future<void> updateComment({
    required String taskId,
    required String commentId,
    required String text,
  }) async {
    await _db
        .collection(_col)
        .doc(taskId)
        .collection(_comments)
        .doc(commentId)
        .update({
          'text': text,
          'editedAt': Timestamp.now(),
        });
  }

  Future<void> deleteComment({
    required String taskId,
    required String commentId,
  }) async {
    await _db
        .collection(_col)
        .doc(taskId)
        .collection(_comments)
        .doc(commentId)
        .delete();
  }
}
