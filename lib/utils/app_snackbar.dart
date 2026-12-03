import 'package:flutter/material.dart';

class AppSnackBar {
  /// Menampilkan SnackBar kustom yang konsisten di seluruh aplikasi SIGAP
  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    // Sembunyikan SnackBar sebelumnya jika ada agar tidak menumpuk
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: isError ? const Color(0xFFB42318) : const Color(0xFF0F766E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
