import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class UserProvider extends ChangeNotifier {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userDocSub;

  User? _firebaseUser;
  String _nim = '';
  String _name = 'Pengguna';
  String _prodi = 'Sivitas Akademika';
  String _role = 'student';
  String? _photoUrl;
  bool _isLoading = false;

  UserProvider({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance {
    _authSub = _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  User? get firebaseUser => _firebaseUser;
  String get uid => _firebaseUser?.uid ?? '';
  String get nim => _nim;
  String get name => _name;
  String get prodi => _prodi;
  String get role => _role;
  String? get photoUrl => _photoUrl;
  bool get isAdmin => _role == 'admin';
  bool get isLoading => _isLoading;

  void _onAuthStateChanged(User? user) {
    _userDocSub?.cancel();
    _userDocSub = null;
    _firebaseUser = user;

    if (user == null) {
      _nim = '';
      _name = 'Pengguna';
      _prodi = 'Sivitas Akademika';
      _role = 'student';
      _photoUrl = null;
      _isLoading = false;
      notifyListeners();
      return;
    }

    final extractedNim = user.email?.split('@').first ?? '';
    _nim = extractedNim;

    if (extractedNim.isEmpty) {
      _name = 'Pengguna SIGAP';
      _prodi = 'Sivitas Akademika';
      _role = 'student';
      _photoUrl = null;
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    _userDocSub = _firestore
        .collection('users')
        .doc(extractedNim)
        .snapshots()
        .listen(
      (doc) {
        if (doc.exists) {
          final data = doc.data();
          _name = data?['name'] ?? 'Mahasiswa SIGAP';
          _prodi = data?['Prodi'] ?? data?['studyProgram'] ?? 'S-1 Ilmu Komputer';
          _role = data?['role'] ?? 'student';
          _photoUrl = data?['photoUrl'] ?? data?['profileImage'];
        } else {
          _name = 'Pengguna SIGAP';
          _prodi = 'Sivitas Akademika';
          _role = 'student';
          _photoUrl = null;
        }
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('UserProvider stream error: $error');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _userDocSub?.cancel();
    super.dispose();
  }
}
