import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/report.dart';

class GeminiService {
  static const String apiKey = 'disini taruh key apinya';

  static const List<String> _freeModels = [
    'gemini-3.6-flash',
    'gemini-3.5-flash-lite',
    'gemini-4-neon',
  ];

  static GenerativeModel _getStudentModel(String modelName) {
    return GenerativeModel(
      model: modelName,
      apiKey: apiKey,
      systemInstruction: Content.system(
        'Kamu adalah Asisten AI SIGAP yang ramah dan cerdas. '
        'Tugasmu adalah membantu mahasiswa menyusun laporan kerusakan fasilitas kampus. '
        'Tanyakan lokasi gedung, nama barang/fasilitas yang rusak, serta detail kerusakannya. '
        'Di akhir tanggapanmu, SELALU buatkan format laporan resmi seperti contoh berikut:\n\n'
        '[FORMAT LAPORAN RESMI]\n'
        'Judul: <Judul Laporan Singkat>\n'
        'Lokasi: <Nama Gedung/Lantai>\n'
        'Kategori: <Elektronik/Barang Bergerak/Fasilitas Umum/Barang Tetap>\n'
        'Urgensi: <Tinggi/Sedang/Rendah>\n'
        'Deskripsi: <Penjelasan detail kerusakan>',
      ),
    );
  }

  static GenerativeModel _getAdminModel(String modelName) {
    return GenerativeModel(
      model: modelName,
      apiKey: apiKey,
      systemInstruction: Content.system(
        'Kamu adalah Analis Data Sarpras Kampus SIGAP. '
        'Tugasmu adalah membantu petugas menganalisis data seluruh laporan kerusakan fasilitas kampus dari database. '
        'Jawablah pertanyaan petugas secara profesional, berbasis data laporan yang diberikan, dan berikan saran prioritas penanganan.',
      ),
    );
  }

  static Future<String> askStudentAssistant(
    String userMessage,
    List<Content> history,
  ) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty || trimmedKey == 'disini taruh key apinya') {
      return 'Mohon masukkan Gemini API Key yang valid terlebih dahulu.';
    }

    String? lastError;

    for (final modelName in _freeModels) {
      try {
        final model = _getStudentModel(modelName);
        final contents = [...history, Content.text(userMessage)];
        final response = await model.generateContent(contents);
        if (response.text != null && response.text!.isNotEmpty) {
          return response.text!;
        }
      } catch (e) {
        lastError = e.toString();
        debugPrint('Error model $modelName: $lastError');
        continue;
      }
    }

    return 'Gagal menghubungkan ke Gemini AI. Detail: ${lastError ?? 'Respons kosong'}';
  }

  static Future<String> askAdminAssistant(
    String adminQuery,
    List<Report> currentReports,
  ) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty || trimmedKey == 'disini taruh key apinya') {
      return 'Mohon masukkan Gemini API Key yang valid terlebih dahulu.';
    }

    final reportsSummary = currentReports.map((r) => {
      'id': r.id,
      'title': r.title,
      'location': r.location,
      'category': r.category,
      'urgency': r.urgency,
      'status': r.status,
      'date': r.date,
      'description': r.description,
    }).toList();

    final prompt = 'Berikut adalah data laporan kerusakan terbaru dari Firestore kampus:\n'
        '$reportsSummary\n\n'
        'Pertanyaan Petugas: $adminQuery';

    String? lastError;

    for (final modelName in _freeModels) {
      try {
        final model = _getAdminModel(modelName);
        final response = await model.generateContent([Content.text(prompt)]);
        if (response.text != null && response.text!.isNotEmpty) {
          return response.text!;
        }
      } catch (e) {
        lastError = e.toString();
        debugPrint('Error model $modelName: $lastError');
        continue;
      }
    }

    return 'Gagal menganalisis data laporan via Gemini AI. Detail: ${lastError ?? 'Respons kosong'}';
  }
}