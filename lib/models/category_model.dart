class CategoryModel {
  final String id;
  String name;
  String code;
  String type; // Jenis Fasilitas
  String description;
  String referenceNote; // Catatan Referensi / Keterangan (Field 5)
  bool isActive; // Status Aktif Master Data

  CategoryModel({
    required this.id,
    required this.name,
    required this.code,
    required this.type,
    required this.description,
    this.referenceNote = 'Kategori standar fasilitas SIGAP',
    this.isActive = true,
  });

  // Konversi Objek ke Map untuk Firestore
  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'code': code,
        'type': type,
        'description': description,
        'referenceNote': referenceNote,
        'isActive': isActive,
      };

  // Konversi Map dari Firestore ke Objek CategoryModel (Mendukung berbagai variasi huruf besar/kecil)
  factory CategoryModel.fromMap(Map<String, dynamic> map) => CategoryModel(
        id: map['id'] ?? map['ID'] ?? '',
        name: map['name'] ?? map['NAME'] ?? '',
        code: map['code'] ?? map['CODE'] ?? '',
        type: map['type'] ?? map['TYPE'] ?? '',
        description: map['description'] ?? map['DESCRIPTION'] ?? '',
        referenceNote: map['referenceNote'] ?? map['referencenote'] ?? 'Kategori standar fasilitas SIGAP',
        isActive: map['isActive'] ?? true,
      );
}
