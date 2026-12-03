import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<User?> signIn({
    required String identity,
    required String password,
  }) async {
    final trimmedIdentity = identity.trim();
    final trimmedPassword = password.trim();

    if (trimmedIdentity.isEmpty || trimmedPassword.isEmpty) {
      throw 'NIM/NIP dan Password tidak boleh kosong!';
    }

    String emailToUse = trimmedIdentity;
    if (!trimmedIdentity.contains('@')) {
      emailToUse = '$trimmedIdentity@student.testing.ac.id';
    }

    final UserCredential credential = await _auth.signInWithEmailAndPassword(
      email: emailToUse,
      password: trimmedPassword,
    );

    final user = credential.user;
    if (user != null) {
      final nim = user.email?.split('@').first ?? 'user';
      final userDocRef = FirebaseFirestore.instance.collection('users').doc(nim);
      final docSnap = await userDocRef.get();

      if (!docSnap.exists) {
        final isAdmin = user.email?.contains('admin') ?? false;

        await userDocRef.set({
          'uid': user.uid,
          'nim': nim,
          'name': isAdmin ? 'Petugas Admin' : 'Mahasiswa SIGAP',
          'studyProgram': isAdmin ? 'Manajemen Sarpras' : 'S-1 Ilmu Komputer',
          'email': user.email,
          'role': isAdmin ? 'admin' : 'student',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }

    return user;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
