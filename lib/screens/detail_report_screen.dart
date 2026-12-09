import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'dart:convert';

import '../models/report.dart';
import '../models/notification_model.dart';
import '../providers/user_provider.dart';
import '../utils/snackbar_helper.dart';
import '../widgets/app_scaffold_widget.dart';
import 'form_report_screen.dart';

class DetailReportScreen extends StatefulWidget {
  final Report report;

  const DetailReportScreen({super.key, required this.report});

  @override
  State<DetailReportScreen> createState() => _DetailReportScreenState();
}

class _DetailReportScreenState extends State<DetailReportScreen> {
  late Report _currentReport;
  bool _isUpdatingStatus = false;
  late String _selectedStatus;

  final List<String> _statuses = [
    'Menunggu Verifikasi',
    'Diproses',
    'Selesai',
  ];

  @override
  void initState() {
    super.initState();
    _currentReport = widget.report;
    _selectedStatus = widget.report.status;
  }

  Future<void> _updateReportStatus(String newStatus) async {
    setState(() => _isUpdatingStatus = true);

    try {
      final newColor = Report.getStatusColor(newStatus);

      await FirebaseFirestore.instance.collection('reports').doc(_currentReport.id).update({
        'status': newStatus,
        'statusColorValue': newColor.value,
      });

      if (_currentReport.userId != null && _currentReport.userId!.isNotEmpty) {
        final notifId = FirebaseFirestore.instance.collection('notifications').doc().id;
        final notification = NotificationModel(
          id: notifId,
          userId: _currentReport.userId!,
          title: 'Status Laporan Berubah',
          message: 'Laporan "${_currentReport.title}" kini berstatus: $newStatus.',
          timestamp: DateTime.now(),
        );
        await FirebaseFirestore.instance.collection('notifications').doc(notifId).set(notification.toMap());
      }

      setState(() {
        _currentReport.status = newStatus;
        _currentReport.statusColor = newColor;
        _selectedStatus = newStatus;
      });

      if (!mounted) return;
      SnackbarHelper.show(context, 'Status laporan berhasil diperbarui ke: $newStatus');
    } catch (e) {
      if (!mounted) return;
      SnackbarHelper.show(context, 'Gagal memperbarui status: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isUpdatingStatus = false);
    }
  }

  Widget _buildImageWidget(String imagePath) {
    if (imagePath.startsWith('data:image')) {
      final base64String = imagePath.split(',').last;
      return Image.memory(
        base64Decode(base64String),
        fit: BoxFit.cover,
        width: double.infinity,
        height: 220,
        errorBuilder: (ctx, err, stack) => _buildPlaceholderImage(),
      );
    } else if (imagePath.startsWith('http')) {
      return Image.network(
        imagePath,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 220,
        errorBuilder: (ctx, err, stack) => _buildPlaceholderImage(),
      );
    } else {
      return _buildPlaceholderImage();
    }
  }

  Widget _buildPlaceholderImage() {
    return Container(
      height: 220,
      width: double.infinity,
      color: Colors.grey[300],
      child: const Center(
        child: Icon(Icons.broken_image_rounded, size: 50, color: Colors.grey),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final isAdmin = userProvider.isAdmin;
    final currentUserId = userProvider.uid;
    final currentNim = userProvider.nim;
    final isOwner = _currentReport.userId == currentUserId || _currentReport.userId == currentNim;
    final canEditOrDelete = isOwner && _currentReport.status == 'Menunggu Verifikasi';

    return AppScaffold(
      title: 'Detail Laporan',
      padding: EdgeInsets.zero,
      actions: [
        if (canEditOrDelete) ...[
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Laporan',
            onPressed: () async {
              final updatedReport = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FormReportScreen(report: _currentReport),
                ),
              );

              if (updatedReport != null && updatedReport is Report) {
                setState(() {
                  _currentReport = updatedReport;
                  _selectedStatus = updatedReport.status;
                });
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: 'Hapus Laporan',
            onPressed: () {
              _showDeleteConfirmationDialog(context);
            },
          ),
        ],
      ],
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_currentReport.imagePath != null && _currentReport.imagePath!.isNotEmpty)
              _buildImageWidget(_currentReport.imagePath!)
            else
              _buildPlaceholderImage(),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Chip(
                        label: Text(
                          _currentReport.status,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        backgroundColor: _currentReport.statusColor,
                      ),
                      Text(
                        _currentReport.date,
                        style: const TextStyle(color: Color(0xFF627D98), fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (isOwner && !canEditOrDelete) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.lock_outline, color: Colors.amber, size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Laporan yang telah diproses atau selesai tidak dapat diubah atau dihapus kembali.',
                              style: TextStyle(fontSize: 12, color: Color(0xFF486581), fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (isAdmin) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF001F41).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF001F41).withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.build_circle_outlined, color: Color(0xFF001F41)),
                              SizedBox(width: 8),
                              Text(
                                'Tindak Lanjut Laporan',
                                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF001F41)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text('Pilih Status Penanganan:', style: TextStyle(fontSize: 12, color: Color(0xFF627D98))),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _statuses.contains(_selectedStatus) ? _selectedStatus : _statuses.first,
                                  decoration: const InputDecoration(
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                  items: _statuses
                                      .map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13))))
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _selectedStatus = val);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              ElevatedButton(
                                onPressed: _isUpdatingStatus ? null : () => _updateReportStatus(_selectedStatus),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF001F41),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                ),
                                child: _isUpdatingStatus
                                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : const Text('Simpan'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  Text(
                    _currentReport.title,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF102A43)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 18, color: Color(0xFF001F41)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _currentReport.location,
                          style: const TextStyle(fontSize: 14, color: Color(0xFF486581), fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.category_outlined, size: 18, color: Color(0xFF001F41)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Kategori: ${_currentReport.category}',
                          style: const TextStyle(fontSize: 14, color: Color(0xFF486581)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.warning_amber_rounded, size: 18, color: Colors.orange),
                      const SizedBox(width: 4),
                      Text(
                        'Urgensi: ${_currentReport.urgency}',
                        style: const TextStyle(fontSize: 14, color: Color(0xFF486581)),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  const Text(
                    'Deskripsi Kerusakan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF102A43)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _currentReport.description,
                    style: const TextStyle(fontSize: 14, color: Color(0xFF334E68), height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan'),
        content: const Text('Apakah Anda yakin ingin membatalkan/menghapus laporan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context, {'action': 'delete', 'id': _currentReport.id});
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
