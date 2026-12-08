import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_page.dart';
import 'edit_profile_view.dart';
import 'history_view.dart';
import 'category_location_list_screen.dart';
import '../services/auth_service.dart';
import '../utils/snackbar_helper.dart';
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
  String nim = 'Memuat...';
  String role = 'student';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userNim = user.email?.split('@').first ?? '';
      if (userNim.isNotEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userNim)
            .get();

        if (doc.exists) {
          final data = doc.data();
          setState(() {
            name = data?['name'] ?? 'Mahasiswa SIGAP';
            study = data?['studyProgram'] ?? 'S-1 Ilmu Komputer';
            nim = userNim;
            role = data?['role'] ?? 'student';
            isLoading = false;
          });
          return;
        }
      }
    }

    setState(() {
      name = 'Pengguna SIGAP';
      study = 'Sivitas Akademika';
      nim = '241401000';
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Profil Saya',
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F766E)))
          : ListView(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF0F766E).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 32,
                        backgroundColor: Color(0xFF0F766E),
                        child: Icon(Icons.person, size: 36, color: Colors.white),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF102A43),
                                    ),
                                  ),
                                ),
                                if (role == 'admin')
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0F766E),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'PETUGAS',
                                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              study,
                              style: const TextStyle(
                                color: Color(0xFF627D98),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'NIM/NIP: $nim',
                              style: const TextStyle(
                                color: Color(0xFF829AB1),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Pengaturan Akun',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ProfileMenuTile(
                  icon: Icons.person_outline_rounded,
                  title: 'Ubah data diri',
                  subtitle: 'Perbarui nama dan program studi Anda',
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

                      SnackbarHelper.show(context, 'Profil berhasil diperbarui');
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
                if (role == 'admin') ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Manajemen Kategori & Gedung',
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
                ],
                const SizedBox(height: 24),
                const Text(
                  'Sesi aplikasi',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ProfileMenuTile(
                  icon: Icons.logout_rounded,
                  title: 'Keluar dari aplikasi',
                  subtitle: 'Akhiri sesi dan kembali ke halaman login',
                  textColor: Colors.red,
                  onTap: () async {
                    await _authService.signOut();
                    if (!mounted) return;
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginPage(),
                      ),
                      (route) => false,
                    );
                  },
                ),
              ],
            ),
    );
  }
}
