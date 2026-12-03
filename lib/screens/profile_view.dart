import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_page.dart';
import 'edit_profile_view.dart';
import 'history_view.dart';
import 'category_location_list_screen.dart';
import '../services/auth_service.dart';
import '../utils/app_snackbar.dart';
import '../widgets/app_scaffold_widget.dart';
import '../widgets/profile_menu_tile_widget.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final AuthService _authService = AuthService();
  
  String name = 'Memuat...';
  String study = 'Memuat...';
  String nim = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    final nimOrPrefix = user?.email?.split('@').first ?? '';

    if (nimOrPrefix.isNotEmpty) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(nimOrPrefix)
            .get();
            
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          if (mounted) {
            setState(() {
              name = data['name'] ?? 'Mahasiswa SIGAP';
              study = data['studyProgram'] ?? 'S-1 Ilmu Komputer';
              nim = data['nim'] ?? nimOrPrefix;
              _isLoading = false;
            });
          }
          return;
        }
      } catch (e) {
        // Fallback jika gagal
      }
    }

    if (mounted) {
      setState(() {
        name = 'Mahasiswa SIGAP';
        study = 'S-1 Ilmu Komputer';
        nim = nimOrPrefix;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Profil & Pengaturan',
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F766E)))
          : ListView(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE1E8E8)),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 36,
                        backgroundColor: Color(0xFFD7F1ED),
                        child: Icon(
                          Icons.person_rounded,
                          size: 38,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Mahasiswa • $study',
                              style: const TextStyle(color: Color(0xFF627D98)),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'NIM $nim',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF829AB1),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.verified_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Akun saya',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ProfileMenuTile(
                  icon: Icons.person_outline_rounded,
                  title: 'Ubah data diri',
                  subtitle: 'Perbarui nama, program studi, dan foto profil',
                  onTap: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditProfileView(
                          initialName: name,
                          initialStudy: study,
                          initialNim: nim,
                        ),
                      ),
                    );
                    if (result != null && result is Map) {
                      if (!mounted) return;
                      setState(() {
                        name = result['name'] ?? name;
                        study = result['study'] ?? study;
                      });

                      AppSnackBar.show(context, 'Perubahan profil berhasil disimpan ke Firestore');
                    }
                  },
                ),
                ProfileMenuTile(
                  icon: Icons.history_rounded,
                  title: 'Riwayat laporan pribadi',
                  subtitle: 'Lihat perkembangan laporan yang pernah dibuat',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const HistoryView()),
                    );
                  },
                ),
                const SizedBox(height: 24),
                const Text(
                  'Master Data & Referensi',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ProfileMenuTile(
                  icon: Icons.folder_shared_rounded,
                  title: 'Kategori & Lokasi Gedung',
                  subtitle: 'Kelola jenis fasilitas dan barang inventaris kampus',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CategoryLocationListScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                const Text(
                  'Sesi aplikasi',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ProfileMenuTile(
                  icon: Icons.logout_rounded,
                  title: 'Keluar dari akun',
                  subtitle: 'Kembali ke halaman masuk SIGAP',
                  onTap: () async {
                    // Sign out dari Firebase Auth
                    await _authService.signOut();

                    if (!context.mounted) return;
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginPage()),
                    );
                  },
                ),
              ],
            ),
    );
  }
}
