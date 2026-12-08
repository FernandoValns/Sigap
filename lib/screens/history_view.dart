import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/report.dart';
import 'detail_report_screen.dart';
import '../widgets/app_scaffold_widget.dart';
import '../widgets/report_card_widget.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final nim = currentUser?.email?.split('@').first ?? '';

    return AppScaffold(
      title: 'Riwayat Laporan',
      body: FutureBuilder<DocumentSnapshot>(
        future: nim.isNotEmpty
            ? FirebaseFirestore.instance.collection('users').doc(nim).get()
            : null,
        builder: (context, userSnapshot) {
          bool isAdmin = false;
          if (userSnapshot.hasData && userSnapshot.data != null && userSnapshot.data!.exists) {
            final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
            isAdmin = userData?['role'] == 'admin';
          }

          final Query reportsQuery = isAdmin
              ? FirebaseFirestore.instance.collection('reports')
              : FirebaseFirestore.instance
                  .collection('reports')
                  .where('userId', whereIn: [currentUser?.uid, nim]);

          return StreamBuilder<QuerySnapshot>(
            stream: reportsQuery.snapshots(),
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
              if (docs.isEmpty) {
                return Center(
                  child: Text(
                    isAdmin
                        ? 'Belum ada laporan masuk dari civitas akademika.'
                        : 'Belum ada riwayat laporan.\nLaporan yang Anda kirimkan akan muncul di sini.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF627D98)),
                  ),
                );
              }

              final reports = docs
                  .map((doc) => Report.fromMap(doc.data() as Map<String, dynamic>))
                  .toList();

              return ListView(
                children: [
                  Text(
                    isAdmin ? 'Semua Laporan' : 'Riwayat Laporan Saya',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAdmin
                        ? 'Daftar seluruh laporan kerusakan fasilitas kampus.'
                        : 'Daftar laporan kerusakan yang telah Anda kirimkan.',
                    style: const TextStyle(color: Color(0xFF627D98)),
                  ),
                  const SizedBox(height: 20),
                  ...reports.map((report) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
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
          );
        },
      ),
    );
  }
}
