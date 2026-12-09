import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'edit_profile_view.dart';
import 'history_view.dart';
import 'category_location_list_screen.dart';
import '../providers/user_provider.dart';
import '../services/auth_service.dart';
import '../widgets/app_scaffold_widget.dart';
import '../widgets/profile_menu_tile_widget.dart';
import '../widgets/gradient_container.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  Widget _buildAvatar(String? photoUrl) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      if (photoUrl.startsWith('data:image')) {
        final base64String = photoUrl.split(',').last;
        return CircleAvatar(
          radius: 32,
          backgroundImage: MemoryImage(base64Decode(base64String)),
        );
      } else if (photoUrl.startsWith('http')) {
        return CircleAvatar(
          radius: 32,
          backgroundImage: NetworkImage(photoUrl),
        );
      }
    }
    return const CircleAvatar(
      radius: 32,
      backgroundColor: Colors.white24,
      child: Icon(Icons.person, size: 36, color: Colors.white),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final authService = AuthService();

    return AppScaffold(
      title: 'Profil Saya',
      body: userProvider.isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF001F41)))
          : ListView(
              children: [
                GradientContainer(
                  child: Row(
                    children: [
                      _buildAvatar(userProvider.photoUrl),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    userProvider.name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                if (userProvider.isAdmin)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.2),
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
                              userProvider.prodi,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'NIM/NIP: ${userProvider.nim}',
                              style: const TextStyle(
                                color: Colors.white60,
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
                  title: 'Detail & foto profil',
                  subtitle: 'Lihat data diri & ubah foto profil Anda',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditProfileView(
                          initialName: userProvider.name,
                          initialStudy: userProvider.prodi,
                          initialNim: userProvider.nim,
                        ),
                      ),
                    );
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
                if (userProvider.isAdmin) ...[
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
                    await authService.signOut();
                    if (context.mounted) {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    }
                  },
                ),
              ],
            ),
    );
  }
}
