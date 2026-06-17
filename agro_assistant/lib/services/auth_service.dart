import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stream of User Auth State changes
  Stream<User?> get user => _auth.authStateChanges();

  // Sign in
  Future<UserCredential> signIn(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  // Register
  Future<UserCredential> register({
    required String email,
    required String password,
    required String displayName,
    required String phone,
  }) async {
    final creds = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final user = creds.user;
    if (user != null) {
      // Create user document in Firestore matching the web structure
      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': email,
        'displayName': displayName,
        'role': 'buyer', // Default role is buyer
        'phone': phone,
        'address': {},
        'profileImageUrl': '',
        'isApproved': true,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return creds;
  }

  // Get User Profile Document
  Stream<DocumentSnapshot<Map<String, dynamic>>> getUserProfile(String uid) {
    return _db.collection('users').doc(uid).snapshots();
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
