import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/report.dart';
import '../models/category_model.dart';
import '../models/location_model.dart';
import '../models/notification_model.dart';
import '../utils/location_helper.dart';
import '../utils/image_helper.dart';
import '../utils/snackbar_helper.dart';
import '../widgets/app_scaffold_widget.dart';

class FormReportScreen extends StatefulWidget {
  final Report? report;

  const FormReportScreen({super.key, this.report});

  @override
  State<FormReportScreen> createState() => _FormReportScreenState();
}

class _FormReportScreenState extends State<FormReportScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _gpsAddressController;

  List<CategoryModel> _categories = [];
  List<LocationModel> _locations = [];
  bool _isLoadingMasterData = true;

  String _selectedCategoryId = '';
  String? _selectedLocationId;
  String _selectedUrgency = 'Sedang';

  double? _latitude;
  double? _longitude;
  bool _isLoadingLocation = false;

  File? _selectedImage;
  String? _existingImageUrl;

  final List<String> _urgencies = ['Rendah', 'Sedang', 'Tinggi'];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.report?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.report?.description ?? '',
    );
    _gpsAddressController = TextEditingController(
      text: widget.report?.location ?? '',
    );

    if (widget.report?.imagePath != null) {
      _existingImageUrl = widget.report!.imagePath;
      if (!kIsWeb && !_existingImageUrl!.startsWith('http') && !_existingImageUrl!.startsWith('data:image')) {
        _selectedImage = File(_existingImageUrl!);
      }
    }

    _latitude = widget.report?.latitude;
    _longitude = widget.report?.longitude;
    _selectedUrgency = widget.report?.urgency ?? 'Sedang';
    if (widget.report != null) {
      _selectedCategoryId = widget.report!.categoryId;
      _selectedLocationId = widget.report!.locationId;
    }

    _fetchMasterData();
  }

  String _getFormattedDate() {
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  Future<void> _fetchMasterData() async {
    try {
      final catSnap = await FirebaseFirestore.instance.collection('categories').get();
      final locSnap = await FirebaseFirestore.instance.collection('locations').get();

      setState(() {
        _categories = catSnap.docs
            .map((d) => CategoryModel.fromMap(d.data()))
            .where((c) => c.isActive || c.id == _selectedCategoryId)
            .toList();
        _locations = locSnap.docs
            .map((d) => LocationModel.fromMap(d.data()))
            .where((l) => l.isActive || l.id == _selectedLocationId)
            .toList();

        if (_categories.isNotEmpty && (_selectedCategoryId.isEmpty || !_categories.any((c) => c.id == _selectedCategoryId))) {
          _selectedCategoryId = _categories.first.id;
        }

        if (_locations.isNotEmpty && (_selectedLocationId == null || (_selectedLocationId != 'custom_gps' && !_locations.any((l) => l.id == _selectedLocationId)))) {
          _selectedLocationId = _locations.first.id;
        }

        _isLoadingMasterData = false;
      });
    } catch (e) {
      setState(() => _isLoadingMasterData = false);
      if (mounted) {
        SnackbarHelper.show(context, 'Gagal memuat data master: $e', isError: true);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _gpsAddressController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

    try {
      final locationData = await LocationHelper.getCurrentAddressWithCoordinates();
      
      setState(() {
        _latitude = locationData['latitude'];
        _longitude = locationData['longitude'];
        _selectedLocationId = 'custom_gps';
        _gpsAddressController.text = locationData['address'];
      });
    } catch (e) {
      if (mounted) {
        SnackbarHelper.show(context, e.toString(), isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await ImageHelper.pickImage(source);
    if (file != null) {
      setState(() {
        _selectedImage = file;
      });
    }
  }

  Future<void> _saveForm() async {
    if (widget.report != null && widget.report!.status != 'Menunggu Verifikasi') {
      SnackbarHelper.show(context, 'Laporan yang telah diproses atau selesai tidak dapat diubah.', isError: true);
      return;
    }

    final isValid = _formKey.currentState!.validate();

    if (_selectedImage == null && _existingImageUrl == null) {
      SnackbarHelper.show(context, 'Foto bukti kerusakan wajib diunggah!', isError: true);
      return;
    }

    if (isValid) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(color: Color(0xFF001F41)),
        ),
      );

      try {
        String? imageUrl = _existingImageUrl;

        if (_selectedImage != null) {
          imageUrl = await ImageHelper.convertFileToBase64(_selectedImage!);
        }

        final selectedCatObj = _categories.firstWhere(
          (c) => c.id == _selectedCategoryId,
          orElse: () => CategoryModel(
            id: _selectedCategoryId,
            name: 'Fasilitas Umum',
            code: 'GEN',
            type: 'Fasilitas Umum',
            description: '',
          ),
        );

        String finalLocationName = _gpsAddressController.text;
        if (_selectedLocationId != 'custom_gps' && _selectedLocationId != null) {
          final selectedLocObj = _locations.firstWhere(
            (l) => l.id == _selectedLocationId,
            orElse: () => LocationModel(
              id: _selectedLocationId!,
              name: finalLocationName,
              code: 'LOC',
              zoneOrFloor: '1',
              pic: '',
            ),
          );
          finalLocationName = selectedLocObj.name;
        }

        final reportId = widget.report?.id ??
            FirebaseFirestore.instance.collection('reports').doc().id;

        final currentUser = FirebaseAuth.instance.currentUser;
        final userIdToSave = widget.report?.userId ?? currentUser?.uid ?? '';

        final newReport = Report(
          id: reportId,
          title: _titleController.text,
          categoryId: _selectedCategoryId,
          category: selectedCatObj.name,
          locationId: _selectedLocationId ?? 'custom_gps',
          location: finalLocationName,
          urgency: _selectedUrgency,
          description: _descriptionController.text,
          date: widget.report?.date ?? _getFormattedDate(),
          status: widget.report?.status ?? 'Menunggu Verifikasi',
          statusColor: Report.getStatusColor(widget.report?.status ?? 'Menunggu Verifikasi'),
          imagePath: imageUrl,
          latitude: _latitude,
          longitude: _longitude,
          userId: userIdToSave,
        );

        await FirebaseFirestore.instance
            .collection('reports')
            .doc(reportId)
            .set(newReport.toMap());

        // Simpan dokumen notifikasi otomatis ke Firestore
        final notifId = FirebaseFirestore.instance.collection('notifications').doc().id;
        final notification = NotificationModel(
          id: notifId,
          userId: userIdToSave,
          title: widget.report == null ? 'Laporan Berhasil Dikirim' : 'Laporan Diperbarui',
          message: widget.report == null
              ? 'Laporan "${newReport.title}" telah diterima dan masuk antrean verifikasi.'
              : 'Perubahan pada laporan "${newReport.title}" telah disimpan.',
          timestamp: DateTime.now(),
        );
        await FirebaseFirestore.instance
            .collection('notifications')
            .doc(notifId)
            .set(notification.toMap());

        if (!mounted) return;
        Navigator.pop(context);
        Navigator.pop(context, newReport);
        SnackbarHelper.show(context, 'Laporan berhasil dikirim!');
      } catch (e) {
        if (!mounted) return;
        Navigator.pop(context);
        SnackbarHelper.show(context, 'Gagal mengirim laporan: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.report != null;

    return AppScaffold(
      title: isEditing ? 'Edit Laporan' : 'Buat Laporan Baru',
      padding: const EdgeInsets.all(16.0),
      body: _isLoadingMasterData
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF001F41)))
          : Form(
              key: _formKey,
              child: ListView(
                  children: [
                    const Text(
                      'Foto Bukti Kerusakan*',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _showImagePickerDialog(),
                      child: Container(
                        height: 180,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: (_selectedImage == null && _existingImageUrl == null)
                                ? Colors.grey
                                : const Color(0xFF001F41),
                            width: 2,
                          ),
                        ),
                        child: _selectedImage != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(_selectedImage!, fit: BoxFit.cover, width: double.infinity),
                              )
                            : (_existingImageUrl != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: _existingImageUrl!.startsWith('data:image')
                                        ? Image.memory(
                                            base64Decode(_existingImageUrl!.split(',').last),
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                          )
                                        : Image.network(_existingImageUrl!, fit: BoxFit.cover, width: double.infinity),
                                  )
                                : const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_a_photo, size: 50, color: Colors.teal),
                                      SizedBox(height: 8),
                                      Text('Ketuk untuk ambil / pilih foto', style: TextStyle(color: Colors.grey)),
                                    ],
                                  )),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Judul Laporan*',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => (value == null || value.isEmpty)
                          ? 'Judul tidak boleh kosong'
                          : null,
                    ),
                    const SizedBox(height: 16),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: _selectedLocationId == 'custom_gps' ||
                                    _locations.any((l) => l.id == _selectedLocationId)
                                ? _selectedLocationId
                                : (_locations.isNotEmpty ? _locations.first.id : 'custom_gps'),
                            decoration: const InputDecoration(
                              labelText: 'Lokasi / Gedung*',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              ..._locations.map(
                                (loc) => DropdownMenuItem(
                                  value: loc.id,
                                  child: Text(loc.name, overflow: TextOverflow.ellipsis),
                                ),
                              ),
                              const DropdownMenuItem(
                                value: 'custom_gps',
                                child: Text('📍 Lokasi Terdeteksi GPS', style: TextStyle(color: Colors.teal)),
                              ),
                            ],
                            onChanged: (val) {
                              setState(() {
                                _selectedLocationId = val;
                                if (val != 'custom_gps') {
                                  final loc = _locations.firstWhere((l) => l.id == val, orElse: () => _locations.first);
                                  _gpsAddressController.text = loc.name;
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isLoadingLocation ? null : _getCurrentLocation,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: _isLoadingLocation
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Icon(Icons.my_location, color: Colors.white),
                          ),
                        ),
                      ],
                    ),

                    if (_selectedLocationId == 'custom_gps') ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _gpsAddressController,
                        decoration: InputDecoration(
                          labelText: 'Detail Alamat / Titik GPS*',
                          border: const OutlineInputBorder(),
                          helperText: (_latitude != null && _longitude != null)
                              ? 'Koordinat: ${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}'
                              : null,
                        ),
                        validator: (value) => (value == null || value.isEmpty)
                            ? 'Detail lokasi wajib diisi'
                            : null,
                      ),
                    ],
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      value: _categories.any((c) => c.id == _selectedCategoryId)
                          ? _selectedCategoryId
                          : (_categories.isNotEmpty ? _categories.first.id : null),
                      decoration: const InputDecoration(
                        labelText: 'Kategori Kerusakan',
                        border: OutlineInputBorder(),
                      ),
                      items: _categories
                          .map(
                            (cat) => DropdownMenuItem(
                              value: cat.id,
                              child: Text(cat.name),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedCategoryId = val);
                      },
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      value: _selectedUrgency,
                      decoration: const InputDecoration(
                        labelText: 'Tingkat Urgensi',
                        border: OutlineInputBorder(),
                      ),
                      items: _urgencies
                          .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedUrgency = val);
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi Kerusakan*',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => (value == null || value.isEmpty)
                          ? 'Deskripsi tidak boleh kosong'
                          : null,
                    ),
                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: _saveForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF001F41),
                        minimumSize: const Size.fromHeight(50),
                      ),
                      child: Text(
                        isEditing ? 'SIMPAN PERUBAHAN' : 'KIRIM LAPORAN',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
    );
  }

  void _showImagePickerDialog() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera (Ambil Foto Langsung)'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeri HP'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }
}
