import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<String?> register({
    required String email,
    required String password,
    required String role,
    String? fullName,
    String? employeeId,
    String? employeeName,
  }) async {
    try {
      UserCredential cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final data = <String, dynamic>{
        'email': email,
        'role': role,
        'createdAt': Timestamp.now(),
      };

      if (fullName != null && fullName.trim().isNotEmpty) {
        data['fullName'] = fullName.trim();
      }
      if (employeeId != null) {
        data['employeeId'] = employeeId;
      }
      if (employeeName != null) {
        data['employeeName'] = employeeName;
      }

      await _db.collection('users').doc(cred.user!.uid).set(data);

      return null; // success
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  Future<String?> createEmployeeUser({
    required String email,
    required String password,
    required String employeeId,
    required String employeeName,
  }) async {
    FirebaseApp? app;
    try {
      app = await Firebase.initializeApp(
        name: 'employee-${DateTime.now().millisecondsSinceEpoch}',
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: app);
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await _db.collection('users').doc(cred.user!.uid).set({
        'email': email,
        'role': 'user',
        'employeeId': employeeId,
        'employeeName': employeeName,
        'createdAt': Timestamp.now(),
      });

      await secondaryAuth.signOut();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    } finally {
      if (app != null) {
        await app.delete();
      }
    }
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}
