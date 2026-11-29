import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Mendapatkan user yang sedang aktif saat ini
  User? get currentUser => _auth.currentUser;

  // status perubahan auth
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// login menggunakan NIM/NIP atau Email universitas
  Future<User?> signIn({
    required String identity,
    required String password,
  }) async {
    final trimmedIdentity = identity.trim();
    final trimmedPassword = password.trim();

    if (trimmedIdentity.isEmpty || trimmedPassword.isEmpty) {
      throw 'NIM/NIP dan Password tidak boleh kosong!';
    }

    // Konversi NIM/NIP otomatis menjadi email universitas jika tidak mengandung '@'
    String emailToUse = trimmedIdentity;
    if (!trimmedIdentity.contains('@')) {
      emailToUse = '$trimmedIdentity@student.testing.ac.id';
    }

    final UserCredential credential = await _auth.signInWithEmailAndPassword(
      email: emailToUse,
      password: trimmedPassword,
    );

    return credential.user;
  }

  /// logout dari akun
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
