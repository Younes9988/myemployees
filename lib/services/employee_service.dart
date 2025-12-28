import 'package:cloud_firestore/cloud_firestore.dart';

class EmployeeService {
  final _db = FirebaseFirestore.instance;
  final String _col = 'employees';

  Stream<QuerySnapshot> streamEmployees() {
    return _db
        .collection(_col)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<String> addEmployee({
    required String fullName,
    required String position,
    required String phone,
    required double salary,
    String? photoUrl,
  }) async {
    final doc = await _db.collection(_col).add({
      'fullName': fullName,
      'position': position,
      'phone': phone,
      'salary': salary,
      'photoUrl': photoUrl,
      'createdAt': Timestamp.now(),
    });
    return doc.id;
  }

  Future<void> updateEmployee({
    required String id,
    required String fullName,
    required String position,
    required String phone,
    required double salary,
  }) async {
    await _db.collection(_col).doc(id).update({
      'fullName': fullName,
      'position': position,
      'phone': phone,
      'salary': salary,
    });
  }

  Future<void> updatePhoto({
    required String id,
    required String photoUrl,
  }) async {
    await _db.collection(_col).doc(id).update({'photoUrl': photoUrl});
  }

  Future<void> deleteEmployee(String id) async {
    await _db.collection(_col).doc(id).delete();
  }
}
