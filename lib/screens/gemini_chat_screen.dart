import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import '../services/gemini_service.dart';
import '../models/report.dart';
import 'form_report_screen.dart';

class GeminiChatScreen extends StatefulWidget {
  const GeminiChatScreen({super.key});

  @override
  State<GeminiChatScreen> createState() => _GeminiChatScreenState();
}

class _GeminiChatScreenState extends State<GeminiChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  final List<Content> _chatHistory = [];

  bool _isLoading = false;
  bool _isAdmin = false;
  List<Report> _reportsList = [];

  @override
  void initState() {
    super.initState();
    _checkRoleAndLoadReports();
  }

  Future<void> _checkRoleAndLoadReports() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final nim = user.email?.split('@').first ?? '';
      if (nim.isNotEmpty) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(nim).get();
        if (doc.exists && doc.data()?['role'] == 'admin') {
          setState(() {
            _isAdmin = true;
          });
        }
      }
    }

    if (_isAdmin) {
      final snap = await FirebaseFirestore.instance.collection('reports').get();
      setState(() {
        _reportsList = snap.docs.map((d) => Report.fromMap(d.data())).toList();
      });
    }

    setState(() {
      _messages.add({
        'sender': 'ai',
        'text': _isAdmin
            ? 'Halo Petugas Sarpras! Saya Analis AI SIGAP. Tanyakan sesuatu tentang data laporan kerusakan kampus di Firestore.'
            : 'Halo! Saya Asisten AI SIGAP. Ada fasilitas kampus yang rusak? Ceritakan ke saya, dan saya akan bantu susunkan laporan yang rapi.',
      });
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    setState(() {
      _messages.add({'sender': 'user', 'text': text});
      _isLoading = true;
    });

    String aiResponse = '';

    if (_isAdmin) {
      aiResponse = await GeminiService.askAdminAssistant(text, _reportsList);
    } else {
      aiResponse = await GeminiService.askStudentAssistant(text, _chatHistory);
      _chatHistory.add(Content.text(text));
      _chatHistory.add(Content.model([TextPart(aiResponse)]));
    }

    if (!mounted) return;

    setState(() {
      _messages.add({'sender': 'ai', 'text': aiResponse});
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isAdmin ? 'Analis Data AI (Sarpras)' : 'Asisten Pelaporan AI',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (!_isAdmin)
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const FormReportScreen()),
                );
              },
              icon: const Icon(Icons.add_a_photo_outlined, color: Color(0xFF0F766E)),
              label: const Text('Ke Form', style: TextStyle(color: Color(0xFF0F766E), fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['sender'] == 'user';

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.78,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? const Color(0xFF0F766E) : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isUser ? 16 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 16),
                      ),
                      border: isUser ? null : Border.all(color: const Color(0xFFE1E8E8)),
                      boxShadow: isUser
                          ? null
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Text(
                      msg['text'] ?? '',
                      style: TextStyle(
                        color: isUser ? Colors.white : const Color(0xFF102A43),
                        height: 1.4,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(color: Color(0xFF0F766E), strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Text('Gemini AI sedang berpikir...', style: TextStyle(color: Color(0xFF627D98), fontSize: 12)),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE1E8E8))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: _isAdmin
                          ? 'Tanyakan data laporan (misal: "Gedung mana terbanyak rusak?")...'
                          : 'Tanyakan bantuan pelaporan fasilitas...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF0F4F8),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isLoading ? null : _sendMessage,
                  icon: const Icon(Icons.send_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
