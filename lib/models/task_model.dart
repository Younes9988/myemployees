import 'package:cloud_firestore/cloud_firestore.dart';

class Task {
  final String id;
  final String title;
  final String description;
  final String employeeId;
  final String employeeName;
  final DateTime date;
  final String status;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.employeeId,
    required this.employeeName,
    required this.date,
    required this.status,
  });

  factory Task.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Task(
      id: doc.id,
      title: (data['title'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      employeeId: (data['employeeId'] ?? '').toString(),
      employeeName: (data['employeeName'] ?? '').toString(),
      date: (data['date'] as Timestamp).toDate(),
      status: (data['status'] ?? 'todo').toString(),
    );
  }
}
