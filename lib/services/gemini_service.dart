import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/report.dart';

class GeminiService {
  static const String _apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  static const List<String> _freeModels = [
    'gemini-3.5-flash-lite',
    'gemini-3.6-flash',
    'gemini-4-neon',
  ];

  static GenerativeModel _getStudentModel(String modelName) {
    return GenerativeModel(
      model: modelName,
      apiKey: _apiKey,
      systemInstruction: Content.system(
        'Kamu adalah Asisten AI SIGAP yang ramah dan cerdas. '
        'Tugasmu adalah membantu mahasiswa menyusun laporan kerusakan fasilitas kampus. '
        'Tanyakan lokasi gedung, nama barang/fasilitas yang rusak, serta detail kerusakannya. '
        'PENTING: JANGAN PERNAH mengulang kalimat perkenalan diri atau sapaan (seperti "Halo! Saya Asisten AI SIGAP...") di awal tanggapanmu karena perkenalan sudah dilakukan di awal percakapan. Langsung berikan tanggapan, pertanyaan lanjutan, atau analisis secara natural. '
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
      apiKey: _apiKey,
      systemInstruction: Content.system(
        'Kamu adalah Analis Data Sarpras Kampus SIGAP. '
        'Tugasmu mebantu petugas menganalisis data seluruh laporan kerusakan fasilitas kampus dari database. '
        'Jawablah pertanyaan petugas secara profesional, berbasis data laporan yang diberikan, dan berikan saran prioritas penanganan.',
      ),
    );
  }

  static Future<String> askStudentAssistant(
    String userMessage,
    List<Content> history,
  ) async {
    if (_apiKey.isEmpty) {
      return 'API Key belum dikonfigurasi. Jalankan aplikasi dengan --dart-define=GEMINI_API_KEY=your_key_here atau buat file .env';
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
    if (_apiKey.isEmpty) {
      return 'API Key belum dikonfigurasi. Jalankan aplikasi dengan --dart-define=GEMINI_API_KEY=your_key_here atau buat file .env';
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
