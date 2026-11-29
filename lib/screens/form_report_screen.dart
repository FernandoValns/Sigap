import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/report.dart';
import '../models/category_model.dart';
import '../models/location_model.dart';

final Geocoding geocoding = Geocoding();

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

  // Master data dari Firestore
  List<CategoryModel> _categories = [];
  List<LocationModel> _locations = [];
  bool _isLoadingMasterData = true;

  // State ID
  String _selectedCategoryId = '';
  String? _selectedLocationId;
  String _selectedUrgency = 'Sedang';

  // State GPS
  double? _latitude;
  double? _longitude;
  bool _isLoadingLocation = false;

  // State Foto
  File? _selectedImage;
  String? _existingImageUrl;
  final ImagePicker _picker = ImagePicker();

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

  Future<void> _fetchMasterData() async {
    try {
      final catSnap = await FirebaseFirestore.instance.collection('categories').get();
      final locSnap = await FirebaseFirestore.instance.collection('locations').get();

      setState(() {
        _categories = catSnap.docs
            .map((d) => CategoryModel.fromMap(d.data()))
            .toList();
        _locations = locSnap.docs
            .map((d) => LocationModel.fromMap(d.data()))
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data master: $e'), backgroundColor: Colors.red),
        );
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
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Layanan GPS tidak aktif. Silakan aktifkan GPS.';
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Izin lokasi ditolak.';
        }
      }
      if (permission == LocationPermission.deniedForever) {
        throw 'Izin lokasi ditolak permanen. Ubah di pengaturan HP.';
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      _latitude = position.latitude;
      _longitude = position.longitude;

      List<Placemark> placemarks = await geocoding.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      String detectedAddress =
          'Titik GPS (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})';
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        detectedAddress =
            '${place.street ?? ''}, ${place.subLocality ?? ''}, ${place.locality ?? ''}'
                .replaceAll(RegExp(r'^, |, $'), '');
      }

      setState(() {
        _selectedLocationId = 'custom_gps';
        _gpsAddressController.text = detectedAddress;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 70,
    );

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _saveForm() async {
    final isValid = _formKey.currentState!.validate();

    if (_selectedImage == null && _existingImageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto bukti kerusakan wajib diunggah!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (isValid) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(color: Color(0xFF0F766E)),
        ),
      );

      try {
        String? imageUrl = _existingImageUrl;

        // Konversi foto ke Base64 (100% Gratis tanpa Firebase Storage)
        if (_selectedImage != null) {
          final bytes = await _selectedImage!.readAsBytes();
          imageUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        }

        // Ambil objek kategori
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

        // Tentukan nama lokasi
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

        final newReport = Report(
          id: reportId,
          title: _titleController.text,
          categoryId: _selectedCategoryId,
          category: selectedCatObj.name,
          locationId: _selectedLocationId ?? 'custom_gps',
          location: finalLocationName,
          urgency: _selectedUrgency,
          description: _descriptionController.text,
          date: widget.report?.date ?? '25 Sep 2026',
          status: widget.report?.status ?? 'Menunggu Verifikasi',
          statusColor: Report.getStatusColor(widget.report?.status ?? 'Menunggu Verifikasi'),
          imagePath: imageUrl,
          latitude: _latitude,
          longitude: _longitude,
        );

        // Simpan ke Firestore
        await FirebaseFirestore.instance
            .collection('reports')
            .doc(reportId)
            .set(newReport.toMap());

        if (!mounted) return;
        Navigator.pop(context); // Tutup loading dialog
        Navigator.pop(context, newReport); // Kembali ke layar sebelumnya
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan berhasil disimpan ke Firestore!')),
        );
      } catch (e) {
        if (!mounted) return;
        Navigator.pop(context); // Tutup loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim laporan: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.report != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Laporan' : 'Buat Laporan Baru'),
      ),
      body: _isLoadingMasterData
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F766E)))
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    // --- AREA FOTO ---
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
                                : Colors.teal,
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

                    // --- JUDUL ---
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

                    // --- DROPDOWN LOKASI / GEDUNG DARI FIRESTORE + TOMBOL GPS ---
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: _selectedLocationId != 'custom_gps' &&
                                    _locations.any((l) => l.id == _selectedLocationId)
                                ? _selectedLocationId
                                : (_locations.isNotEmpty ? _locations.first.id : null),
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

                    // --- DROPDOWN KATEGORI DARI FIRESTORE ---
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
                      onChanged: (val) => setState(() => _selectedCategoryId = val!),
                    ),
                    const SizedBox(height: 16),

                    // --- URGENSI ---
                    DropdownButtonFormField<String>(
                      value: _selectedUrgency,
                      decoration: const InputDecoration(
                        labelText: 'Tingkat Urgensi',
                        border: OutlineInputBorder(),
                      ),
                      items: _urgencies
                          .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                          .toList(),
                      onChanged: (val) => setState(() => _selectedUrgency = val!),
                    ),
                    const SizedBox(height: 16),

                    // --- DESKRIPSI ---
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
                        backgroundColor: const Color(0xFF0F766E),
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
