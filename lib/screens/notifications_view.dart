import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../models/notification_model.dart';
import '../providers/user_provider.dart';
import '../widgets/app_scaffold_widget.dart';

class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final userId = userProvider.uid;
    final nim = userProvider.nim;

    return AppScaffold(
      title: 'Notifikasi Saya',
      padding: EdgeInsets.zero,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('userId', whereIn: [userId, nim])
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF001F41)));
          }

          if (snapshot.hasError) {
            return Center(child: Text('Terjadi kesalahan: ${snapshot.error}'));
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'Belum ada notifikasi.\nPemberitahuan status laporan Anda akan muncul di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF627D98)),
              ),
            );
          }

          final notifications = docs
              .map((d) => NotificationModel.fromMap(d.data() as Map<String, dynamic>))
              .toList();

          notifications.sort((a, b) => (b.timestamp ?? DateTime.now()).compareTo(a.timestamp ?? DateTime.now()));

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final notif = notifications[index];
              return Card(
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF001F41).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.notifications_active_rounded, color: Color(0xFF001F41)),
                  ),
                  title: Text(
                    notif.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(notif.message, style: const TextStyle(color: Color(0xFF334E68))),
                      const SizedBox(height: 6),
                      Text(
                        notif.timestamp != null
                            ? '${notif.timestamp!.day}/${notif.timestamp!.month}/${notif.timestamp!.year} ${notif.timestamp!.hour}:${notif.timestamp!.minute.toString().padLeft(2, '0')}'
                            : 'Baru saja',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF829AB1)),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
