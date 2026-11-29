import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/report.dart';
import 'detail_report_screen.dart';
import '../widgets/app_scaffold_widget.dart';
import '../widgets/report_card_widget.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Riwayat Laporan',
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
          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'Belum ada riwayat laporan di Firestore.\nSemua laporan yang pernah dikirim akan muncul di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF627D98)),
              ),
            );
          }

          final reports = docs
              .map((doc) => Report.fromMap(doc.data() as Map<String, dynamic>))
              .toList();

          return ListView(
            children: [
              const Text(
                'Pantau progres laporanmu',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Semua laporan yang pernah dikirim tersimpan di Cloud Firestore.',
                style: TextStyle(color: Color(0xFF627D98)),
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
      ),
    );
  }
}
