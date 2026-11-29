import 'package:flutter/material.dart';

class Report {
  final String id;
  String title;
  String location;
  String locationId;
  String category;
  String categoryId;
  String urgency;
  String description;
  String date;
  String status; // 'Menunggu Verifikasi', 'Diproses', 'Selesai'
  Color statusColor;
  String? imagePath; // URL foto dari Firebase Storage
  double? latitude;
  double? longitude;

  Report({
    required this.id,
    required this.title,
    required this.location,
    required this.locationId,
    required this.category,
    required this.categoryId,
    required this.urgency,
    required this.description,
    required this.date,
    required this.status,
    required this.statusColor,
    this.imagePath,
    this.latitude,
    this.longitude,
  });

  // Helper untuk menentukan warna status berdasarkan teks status
  static Color getStatusColor(String status) {
    switch (status) {
      case 'Selesai':
        return Colors.green;
      case 'Diproses':
        return Colors.blue;
      case 'Menunggu Verifikasi':
      default:
        return Colors.orange;
    }
  }

  // Konversi Objek Report ke Map untuk Firestore
  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'location': location,
        'locationId': locationId,
        'category': category,
        'categoryId': categoryId,
        'urgency': urgency,
        'description': description,
        'date': date,
        'status': status,
        'statusColorValue': statusColor.value,
        'imagePath': imagePath,
        'latitude': latitude,
        'longitude': longitude,
      };

  // Konversi Map dari Firestore ke Objek Report
  factory Report.fromMap(Map<String, dynamic> map) {
    final statusStr = map['status'] ?? 'Menunggu Verifikasi';
    return Report(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      location: map['location'] ?? '',
      locationId: map['locationId'] ?? '',
      category: map['category'] ?? '',
      categoryId: map['categoryId'] ?? '',
      urgency: map['urgency'] ?? 'Sedang',
      description: map['description'] ?? '',
      date: map['date'] ?? '',
      status: statusStr,
      statusColor: map['statusColorValue'] != null
          ? Color(map['statusColorValue'])
          : getStatusColor(statusStr),
      imagePath: map['imagePath'],
      latitude: map['latitude'] != null ? (map['latitude'] as num).toDouble() : null,
      longitude: map['longitude'] != null ? (map['longitude'] as num).toDouble() : null,
    );
  }
}
