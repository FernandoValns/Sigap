// ignore_for_file: unused_import
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'form_report_screen.dart';
import 'category_location_list_screen.dart';
import 'detail_report_screen.dart';
import 'history_view.dart';
import 'notifications_view.dart';
import '../models/report.dart';
import '../widgets/app_scaffold_widget.dart';
import '../widgets/status_card_widgets.dart';
import '../widgets/report_card_widget.dart';
import '../widgets/gradient_container.dart';
import '../widgets/gemini_chat_bottom_sheet.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'SIGAP - Sistem Pelaporan Kampus',
      actions: [
        IconButton(
          tooltip: 'Notifikasi',
          icon: const Icon(Icons.notifications_none_rounded),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const NotificationsView()),
            );
          },
        ),
        const SizedBox(width: 8),
      ],
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('reports').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF0F766E)),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Terjadi kesalahan: ${snapshot.error}'),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          final reports = docs
              .map((doc) => Report.fromMap(doc.data() as Map<String, dynamic>))
              .toList();

          int menungguCount = reports.where((r) => r.status == 'Menunggu Verifikasi' || r.status == 'Menunggu').length;
          int diprosesCount = reports.where((r) => r.status == 'Diproses').length;
          int selesaiCount = reports.where((r) => r.status == 'Selesai').length;

          return ListView(
            children: [
              _buildWelcomeCard(context),
              const SizedBox(height: 24),
              const Text(
                'Status laporan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  StatusCard(
                    title: 'Menunggu',
                    count: '$menungguCount',
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 10),
                  StatusCard(
                    title: 'Diproses',
                    count: '$diprosesCount',
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 10),
                  StatusCard(
                    title: 'Selesai',
                    count: '$selesaiCount',
                    color: Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildMasterDataCard(context),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Laporan terbaru',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HistoryView(),
                        ),
                      );
                    },
                    child: const Text('Lihat semua'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (reports.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'Belum ada laporan kerusakan.\nBuat laporan baru Anda sekarang!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF627D98)),
                    ),
                  ),
                )
              else
                ...reports.take(5).map((report) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ReportCard(
                        title: report.title,
                        location: report.location,
                        status: report.status,
                        statusColor: report.statusColor,
                        date: report.date,
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DetailReportScreen(report: report),
                            ),
                          );

                          if (result != null && result is Map) {
                            if (result['action'] == 'delete') {
                              await FirebaseFirestore.instance
                                  .collection('reports')
                                  .doc(result['id'])
                                  .delete();
                            }
                          }
                        },
                      ),
                    )),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWelcomeCard(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final nim = user?.email?.split('@').first ?? '';

    return FutureBuilder<DocumentSnapshot>(
      future: nim.isNotEmpty
          ? FirebaseFirestore.instance.collection('users').doc(nim).get()
          : null,
      builder: (context, snapshot) {
        String displayName = 'Pengguna';
        if (snapshot.hasData && snapshot.data != null && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          displayName = data?['name'] ?? 'Pengguna';
        }

        return GradientContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Halo, $displayName!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  CircleAvatar(
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    child: const Icon(Icons.person_outline, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Bantu kampus tetap nyaman. Laporkan fasilitas yang perlu diperbaiki.',
                style: TextStyle(color: Colors.white70, height: 1.4),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const FormReportScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: const Text('Buat laporan'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0F766E),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      GeminiChatBottomSheet.show(context);
                    },
                    icon: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
                    label: const Text('Tanya AI', style: TextStyle(color: Colors.white)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      side: const BorderSide(color: Colors.white54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMasterDataCard(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final nim = user?.email?.split('@').first ?? '';

    return FutureBuilder<DocumentSnapshot>(
      future: nim.isNotEmpty
          ? FirebaseFirestore.instance.collection('users').doc(nim).get()
          : null,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>?;
        final role = data?['role'] ?? 'student';

        if (role != 'admin') {
          return const SizedBox.shrink();
        }

        return InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const CategoryLocationListScreen(),
              ),
            );
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF0F766E).withValues(alpha: 0.25),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.folder_shared_rounded,
                    color: Color(0xFF0F766E),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Manajemen Kategori & Gedung',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: Color(0xFF102A43),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF0F766E),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
