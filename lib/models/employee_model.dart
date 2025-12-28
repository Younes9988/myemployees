import 'package:cloud_firestore/cloud_firestore.dart';

class Employee {
  final String id;
  final String fullName;
  final String position;
  final String phone;
  final double salary;
  final String? photoUrl;
  final Timestamp createdAt;

  Employee({
    required this.id,
    required this.fullName,
    required this.position,
    required this.phone,
    required this.salary,
    required this.createdAt,
    this.photoUrl,
  });

  factory Employee.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Employee(
      id: doc.id,
      fullName: data['fullName'] ?? '',
      position: data['position'] ?? '',
      phone: data['phone'] ?? '',
      salary: (data['salary'] ?? 0).toDouble(),
      photoUrl: data['photoUrl'],
      createdAt: data['createdAt'] ?? Timestamp.now(),
    );
    }
}
