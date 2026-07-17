import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';

// Provider for Gemini service
final geminiServiceProvider = Provider<GeminiService>((ref) {
  final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
  return GeminiService(apiKey: apiKey);
});

// Provider for chat messages state
final chatMessagesProvider =
    NotifierProvider<ChatMessagesNotifier, List<ChatMessage>>(
        ChatMessagesNotifier.new);

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? imagePath;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.imagePath,
  }) : timestamp = timestamp ?? DateTime.now();
}

class ChatMessagesNotifier extends Notifier<List<ChatMessage>> {
  @override
  List<ChatMessage> build() => [];

  void addMessage(ChatMessage message) {
    state = [...state, message];
  }

  void clear() {
    state = [];
  }
}

class GeminiService {
  final String apiKey;
  late final GenerativeModel _model;
  late final GenerativeModel _visionModel;

  GeminiService({required this.apiKey}) {
    _model = GenerativeModel(
      model: 'gemini-flash-latest',
      apiKey: apiKey,
      systemInstruction: Content.system(
        'Kamu adalah "EcoBot", asisten AI ahli pengelolaan sampah untuk aplikasi ZeroSampah. '
        'Tugasmu adalah:\n'
        '1. Mengidentifikasi jenis sampah dari deskripsi atau gambar\n'
        '2. Memberikan saran cara daur ulang dan pengolahan sampah\n'
        '3. Mengedukasi tentang dampak lingkungan dan cara hidup ramah lingkungan\n'
        '4. Memberikan tips pemilahan sampah yang benar\n'
        '5. Menjawab pertanyaan seputar pengelolaan limbah\n\n'
        'Gunakan Bahasa Indonesia yang ramah dan mudah dipahami. '
        'Berikan jawaban yang praktis dan actionable. '
        'Gunakan emoji untuk membuat percakapan lebih menarik. '
        'Jika pengguna mengirim gambar, analisis jenis sampahnya dan berikan saran pengelolaan.',
      ),
    );
    _visionModel = GenerativeModel(
      model: 'gemini-flash-latest',
      apiKey: apiKey,
    );
  }

  Future<String> sendMessage(String message) async {
    try {
      final response = await _model.generateContent([Content.text(message)]);
      return response.text ?? 'Maaf, saya tidak bisa memproses permintaan ini.';
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  Future<String> analyzeImage(XFile imageFile, {String? prompt}) async {
    try {
      final bytes = await File(imageFile.path).readAsBytes();
      final mimeType = imageFile.mimeType ?? 'image/jpeg';

      final content = Content.multi([
        TextPart(prompt ??
            'Identifikasi jenis sampah dalam gambar ini. '
                'Jelaskan: 1) Jenis sampahnya apa, 2) Termasuk kategori apa (organik/anorganik/B3), '
                '3) Cara membuang/mendaur ulang yang benar, 4) Dampak lingkungan jika tidak dikelola dengan baik.'),
        DataPart(mimeType, bytes),
      ]);

      final response = await _visionModel.generateContent([content]);
      return response.text ?? 'Maaf, saya tidak bisa menganalisis gambar ini.';
    } catch (e) {
      return 'Terjadi kesalahan saat menganalisis gambar: $e';
    }
  }
}
