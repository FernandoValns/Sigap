import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category_model.dart';
import '../models/location_model.dart';
import '../utils/snackbar_helper.dart';
import '../widgets/app_scaffold_widget.dart';
import 'category_location_form_screen.dart';

class CategoryLocationListScreen extends StatefulWidget {
  const CategoryLocationListScreen({super.key});

  @override
  State<CategoryLocationListScreen> createState() =>
      _CategoryLocationListScreenState();
}

class _CategoryLocationListScreenState
    extends State<CategoryLocationListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _navigateToAdd(bool isCategory) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CategoryLocationFormScreen(isCategory: isCategory),
      ),
    );
  }

  void _navigateToEditCategory(CategoryModel cat) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CategoryLocationFormScreen(category: cat, isCategory: true),
      ),
    );
  }

  void _navigateToEditLocation(LocationModel loc) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CategoryLocationFormScreen(location: loc, isCategory: false),
      ),
    );
  }

  void _showCategoryDetail(CategoryModel cat) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.category_rounded, color: Color(0xFF001F41)),
            const SizedBox(width: 10),
            Expanded(child: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.bold))),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kode & ID: ${cat.code} (${cat.id})',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF001F41))),
              const SizedBox(height: 10),
              Text('Jenis Fasilitas: ${cat.type}', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              const Text('Deskripsi:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(cat.description),
              const SizedBox(height: 10),
              const Text('Catatan Referensi:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(cat.referenceNote, style: const TextStyle(color: Color(0xFF627D98))),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text('Status: ', style: TextStyle(fontWeight: FontWeight.bold)),
                  Chip(
                    label: Text(cat.isActive ? 'Aktif' : 'Nonaktif', style: const TextStyle(color: Colors.white, fontSize: 11)),
                    backgroundColor: cat.isActive ? Colors.green : Colors.red,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _navigateToEditCategory(cat);
            },
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('Edit'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF001F41)),
          ),
        ],
      ),
    );
  }

  void _showLocationDetail(LocationModel loc) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.apartment_rounded, color: Color(0xFF001F41)),
            const SizedBox(width: 10),
            Expanded(child: Text(loc.name, style: const TextStyle(fontWeight: FontWeight.bold))),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kode & ID: ${loc.code} (${loc.id})',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF001F41))),
              const SizedBox(height: 10),
              Text('Zona / Lantai: ${loc.zoneOrFloor}', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Text('Penanggung Jawab: ${loc.pic}', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              const Text('Catatan Referensi:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(loc.referenceNote, style: const TextStyle(color: Color(0xFF627D98))),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text('Status: ', style: TextStyle(fontWeight: FontWeight.bold)),
                  Chip(
                    label: Text(loc.isActive ? 'Aktif' : 'Nonaktif', style: const TextStyle(color: Colors.white, fontSize: 11)),
                    backgroundColor: loc.isActive ? Colors.green : Colors.red,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _navigateToEditLocation(loc);
            },
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('Edit'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF001F41)),
          ),
        ],
      ),
    );
  }

  void _deleteCategory(String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: const Text('Apakah Anda yakin ingin menghapus kategori fasilitas ini?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await FirebaseFirestore.instance.collection('categories').doc(id).delete();
                if (!mounted) return;
                SnackbarHelper.show(context, 'Kategori berhasil dihapus');
              } catch (e) {
                if (!mounted) return;
                SnackbarHelper.show(context, 'Gagal menghapus: $e', isError: true);
              }
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _deleteLocation(String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Lokasi Gedung'),
        content: const Text('Apakah Anda yakin ingin menghapus lokasi gedung ini?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await FirebaseFirestore.instance.collection('locations').doc(id).delete();
                if (!mounted) return;
                SnackbarHelper.show(context, 'Lokasi gedung berhasil dihapus');
              } catch (e) {
                if (!mounted) return;
                SnackbarHelper.show(context, 'Gagal menghapus: $e', isError: true);
              }
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Manajemen Kategori & Gedung',
      padding: EdgeInsets.zero,
      bottom: TabBar(
        controller: _tabController,
        labelColor: const Color(0xFF001F41),
        unselectedLabelColor: const Color(0xFF627D98),
        indicatorColor: const Color(0xFF001F41),
        tabs: const [
          Tab(text: 'Kategori Fasilitas', icon: Icon(Icons.category_outlined)),
          Tab(text: 'Lokasi Gedung', icon: Icon(Icons.apartment_outlined)),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('categories').snapshots(),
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
                  child: Text('Belum ada data kategori.\nTekan tombol tambah di bawah.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF627D98))),
                );
              }

              final categories = docs.map((doc) => CategoryModel.fromMap(doc.data() as Map<String, dynamic>)).toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
                children: [
                  const Text(
                    'Daftar Kategori Fasilitas',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Kelola jenis fasilitas dan barang inventaris kampus.',
                    style: TextStyle(color: Color(0xFF627D98)),
                  ),
                  const SizedBox(height: 16),
                  ...categories.map((cat) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE2EBF2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.category_rounded, color: Color(0xFF001F41)),
                            ),
                            title: Text(
                              cat.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text('Jenis: ${cat.type} • ${cat.code}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                                const SizedBox(height: 2),
                                Text(cat.description, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF627D98))),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, color: Color(0xFF001F41), size: 20),
                                  onPressed: () => _navigateToEditCategory(cat),
                                  tooltip: 'Edit Kategori',
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Color(0xFFB42318), size: 20),
                                  onPressed: () => _deleteCategory(cat.id),
                                  tooltip: 'Hapus Kategori',
                                ),
                              ],
                            ),
                            onTap: () => _showCategoryDetail(cat),
                          ),
                        ),
                      )),
                ],
              );
            },
          ),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('locations').snapshots(),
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
                  child: Text('Belum ada data lokasi gedung.\nTekan tombol tambah di bawah.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF627D98))),
                );
              }

              final locations = docs.map((doc) => LocationModel.fromMap(doc.data() as Map<String, dynamic>)).toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
                children: [
                  const Text(
                    'Daftar Lokasi Gedung Kampus',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Kelola data lokasi gedung dan area kampus.',
                    style: TextStyle(color: Color(0xFF627D98)),
                  ),
                  const SizedBox(height: 16),
                  ...locations.map((loc) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE2EBF2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.apartment_rounded, color: Color(0xFF001F41)),
                            ),
                            title: Text(
                              loc.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text('Zona: ${loc.zoneOrFloor} • ${loc.code}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                                const SizedBox(height: 2),
                                Text('PJ: ${loc.pic}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF627D98))),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, color: Color(0xFF001F41), size: 20),
                                  onPressed: () => _navigateToEditLocation(loc),
                                  tooltip: 'Edit Lokasi',
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Color(0xFFB42318), size: 20),
                                  onPressed: () => _deleteLocation(loc.id),
                                  tooltip: 'Hapus Lokasi',
                                ),
                              ],
                            ),
                            onTap: () => _showLocationDetail(loc),
                          ),
                        ),
                      )),
                ],
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final isCategoryTab = _tabController.index == 0;
          _navigateToAdd(isCategoryTab);
        },
        backgroundColor: const Color(0xFF001F41),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(_tabController.index == 0 ? 'Tambah Kategori' : 'Tambah Lokasi'),
      ),
    );
  }
}
