import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../providers/user_provider.dart';
import '../utils/image_helper.dart';
import '../utils/snackbar_helper.dart';
import '../widgets/app_scaffold_widget.dart';

class EditProfileView extends StatefulWidget {
  final String initialName;
  final String initialStudy;
  final String initialNim;

  const EditProfileView({
    super.key,
    required this.initialName,
    required this.initialStudy,
    required this.initialNim,
  });

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  bool _isUploadingPhoto = false;

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    try {
      final file = await ImageHelper.pickImage(source);
      if (file == null) return;

      setState(() => _isUploadingPhoto = true);

      final base64Image = await ImageHelper.convertFileToBase64(file);

      if (widget.initialNim.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.initialNim)
            .set({
          'photoUrl': base64Image,
        }, SetOptions(merge: true));
      }

      if (!mounted) return;
      SnackbarHelper.show(context, 'Foto profil berhasil diperbarui');
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.show(context, 'Gagal memperbarui foto profil: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Color(0xFF001F41)),
              title: const Text('Kamera (Ambil Foto Langsung)'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Color(0xFF001F41)),
              title: const Text('Galeri HP'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String? photoUrl) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      if (photoUrl.startsWith('data:image')) {
        final base64String = photoUrl.split(',').last;
        return CircleAvatar(
          radius: 55,
          backgroundImage: MemoryImage(base64Decode(base64String)),
        );
      } else if (photoUrl.startsWith('http')) {
        return CircleAvatar(
          radius: 55,
          backgroundImage: NetworkImage(photoUrl),
        );
      }
    }
    return const CircleAvatar(
      radius: 55,
      backgroundColor: Color(0xFF001F41),
      child: Icon(Icons.person, size: 60, color: Colors.white),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final currentPhotoUrl = userProvider.photoUrl;

    return AppScaffold(
      title: 'Profil & Data Diri',
      padding: EdgeInsets.zero,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: _isUploadingPhoto ? null : _showImageSourceDialog,
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  _buildAvatar(currentPhotoUrl),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFF001F41),
                        shape: BoxShape.circle,
                      ),
                      child: _isUploadingPhoto
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 18,
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _isUploadingPhoto ? null : _showImageSourceDialog,
              icon: const Icon(Icons.edit, size: 16, color: Color(0xFF001F41)),
              label: const Text(
                'Ubah Foto Profil',
                style: TextStyle(color: Color(0xFF001F41), fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              initialValue: widget.initialName,
              readOnly: true,
              decoration: InputDecoration(
                labelText: 'Nama Lengkap',
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                fillColor: Colors.grey[100],
                filled: true,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: widget.initialNim,
              readOnly: true,
              decoration: InputDecoration(
                labelText: 'NIM / NIP',
                prefixIcon: const Icon(Icons.badge_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                fillColor: Colors.grey[100],
                filled: true,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: widget.initialStudy,
              readOnly: true,
              decoration: InputDecoration(
                labelText: 'Program Studi',
                prefixIcon: const Icon(Icons.school_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                fillColor: Colors.grey[100],
                filled: true,
              ),
            ),
            const SizedBox(height: 28),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF001F41).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF001F41).withValues(alpha: 0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_outline, color: Color(0xFF001F41)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Data teks (Nama, NIM/NIP, dan Program Studi) telah terverifikasi oleh sistem dan tidak dapat diubah.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF102A43),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
