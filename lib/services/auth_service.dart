import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  Stream<User?> get perubahanStatusLogin => _auth.authStateChanges();

  Future<UserCredential> login(String email, String kataSandi) {
    return _auth.signInWithEmailAndPassword(email: email, password: kataSandi);
  }

  Future<void> registrasi(
    String email,
    String kataSandi,
    String nama,
    String telepon,
  ) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: kataSandi,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase tidak mengembalikan pengguna yang terdaftar.');
    }

    await _firestore.collection('users').doc(user.uid).set({
      'nama': nama,
      'telepon': telepon,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, dynamic>?> ambilProfil() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final snapshot = await _firestore.collection('users').doc(user.uid).get();
    return snapshot.data();
  }

  Future<void> logout() => _auth.signOut();

  Future<void> kirimEmailResetKataSandi(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }
}
