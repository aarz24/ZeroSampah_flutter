import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import '../cleanup_verification/waste_detection_models.dart';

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

  /// Detects waste in a single image and returns structured result.
  /// Used for the "before" photo in the cleanup verification flow.
  Future<WasteDetectionResult> detectWaste(XFile imageFile) async {
    try {
      final bytes = await File(imageFile.path).readAsBytes();
      final mimeType = imageFile.mimeType ?? 'image/jpeg';

      final prompt =
          'Analisis gambar ini dan deteksi sampah yang ada. '
          'Berikan respons HANYA dalam format JSON (tanpa teks lain, tanpa markdown) dengan struktur berikut:\n'
          '{\n'
          '  "wasteDetected": true/false,\n'
          '  "wasteTypes": ["jenis sampah yang terdeteksi, misal: Plastik, Kertas, Kaca, Logam, Organik, dll"],\n'
          '  "category": "organik/anorganik/B3/campuran",\n'
          '  "estimatedAmount": "estimasi jumlah atau ukuran sampah",\n'
          '  "confidence": angka 0-100 tingkat keyakinan,\n'
          '  "description": "deskripsi singkat kondisi area dan jenis sampah",\n'
          '  "suggestedAction": "saran tindakan penanganan"\n'
          '}\n'
          'Jika tidak ada sampah terdeteksi, set wasteDetected=false dan wasteTypes=[].';

      final content = Content.multi([
        TextPart(prompt),
        DataPart(mimeType, bytes),
      ]);

      final response = await _visionModel.generateContent([content]);
      final text = response.text ?? '';
      final json = parseJsonFromGemini(text);

      if (json != null) {
        return WasteDetectionResult.fromJson(json);
      }

      // Fallback if JSON parsing fails
      return WasteDetectionResult(
        wasteDetected: true,
        wasteTypes: [],
        category: 'Tidak diketahui',
        estimatedAmount: '-',
        confidence: 50,
        description: text.isNotEmpty ? text : 'Tidak dapat menganalisis gambar.',
        suggestedAction: 'Periksa gambar dan coba lagi.',
      );
    } catch (e) {
      return WasteDetectionResult(
        wasteDetected: false,
        wasteTypes: [],
        category: 'Error',
        estimatedAmount: '-',
        confidence: 0,
        description: 'Terjadi kesalahan: $e',
        suggestedAction: 'Coba ambil foto ulang.',
      );
    }
  }

  /// Compares before and after images to verify cleanup.
  /// Verifies: (1) same location, (2) waste was removed, (3) cleanliness score.
  Future<CleanupVerificationResult> verifyCleanup({
    required XFile beforeImage,
    required XFile afterImage,
  }) async {
    try {
      final beforeBytes = await File(beforeImage.path).readAsBytes();
      final afterBytes = await File(afterImage.path).readAsBytes();
      final beforeMime = beforeImage.mimeType ?? 'image/jpeg';
      final afterMime = afterImage.mimeType ?? 'image/jpeg';

      final prompt =
          'Bandingkan dua gambar ini. Gambar PERTAMA adalah foto "SEBELUM" dibersihkan, '
          'gambar KEDUA adalah foto "SESUDAH" dibersihkan.\n\n'
          'Analisis dengan cermat:\n'
          '1. Apakah kedua gambar menunjukkan lokasi/tempat yang SAMA? (perhatikan latar belakang, bangunan, tanaman, struktur lingkungan)\n'
          '2. Apakah sampah yang ada di foto sebelum telah dihapus/dibersihkan di foto sesudah?\n'
          '3. Berapa skor kebersihan setelah pembersihan (0-100)?\n\n'
          'Berikan respons HANYA dalam format JSON (tanpa teks lain, tanpa markdown):\n'
          '{\n'
          '  "sameLocation": true/false,\n'
          '  "locationConfidence": angka 0-100 tingkat keyakinan bahwa ini lokasi yang sama,\n'
          '  "wasteRemoved": true/false,\n'
          '  "cleanupScore": angka 0-100 skor keberhasilan pembersihan,\n'
          '  "summary": "ringkasan singkat perbandingan kedua gambar dalam Bahasa Indonesia",\n'
          '  "removedWasteTypes": ["jenis sampah yang terlihat berhasil dibersihkan"]\n'
          '}';

      final content = Content.multi([
        TextPart(prompt),
        DataPart(beforeMime, beforeBytes),
        DataPart(afterMime, afterBytes),
      ]);

      final response = await _visionModel.generateContent([content]);
      final text = response.text ?? '';
      final json = parseJsonFromGemini(text);

      if (json != null) {
        return CleanupVerificationResult.fromJson(json);
      }

      // Fallback if JSON parsing fails
      return CleanupVerificationResult(
        sameLocation: false,
        locationConfidence: 0,
        wasteRemoved: false,
        cleanupScore: 0,
        summary: text.isNotEmpty ? text : 'Tidak dapat memverifikasi pembersihan.',
        removedWasteTypes: [],
      );
    } catch (e) {
      return CleanupVerificationResult(
        sameLocation: false,
        locationConfidence: 0,
        wasteRemoved: false,
        cleanupScore: 0,
        summary: 'Terjadi kesalahan: $e',
        removedWasteTypes: [],
      );
    }
  }
}
