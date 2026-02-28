import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Sign up + save to Firestore (document id == uid)
  Future<User> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String role,
  }) async {
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = userCredential.user!;
    final docRef = _firestore.collection('users').doc(user.uid);

    final data = {
      'uid': user.uid,
      'email': email.trim(),
      'fullName': fullName.trim(),
      'phone': phone.trim(),
      'role': role.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    };

    try {
      await docRef.set(data);
      return user;
    } catch (e) {
      // rollback auth user if Firestore write fails
      await user.delete();
      rethrow;
    }
  }

  // Sign in and return Firestore user data
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    final userCredential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = userCredential.user!.uid;
    final snap = await _firestore.collection('users').doc(uid).get();

    if (!snap.exists) throw Exception('User document not found in Firestore.');
    return snap.data()!;
  }

  Future<Map<String, dynamic>?> fetchUserByUid(String uid) async {
    final snap = await _firestore.collection('users').doc(uid).get();
    return snap.exists ? snap.data() : null;
  }

  /// Search for users by email or full name. Returns a list of user data maps.
  ///
  /// Currently only supports exact matches on email or fullName. This is a
  /// lightweight helper used by administrators to look up other accounts.
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    if (query.isEmpty) return [];
    final users = <Map<String, dynamic>>[];

    // try email exact match first
    final emailSnap = await _firestore.collection('users').where('email', isEqualTo: query.trim()).get();
    for (var doc in emailSnap.docs) {
      users.add(doc.data());
    }

    // if we didn't find anything yet, try fullName
    if (users.isEmpty) {
      final nameSnap = await _firestore.collection('users').where('fullName', isEqualTo: query.trim()).get();
      for (var doc in nameSnap.docs) {
        users.add(doc.data());
      }
    }

    return users;
  }

  Future<void> signOut() => _auth.signOut();
}
