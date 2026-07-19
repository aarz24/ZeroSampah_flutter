import 'dart:convert';

/// Result of AI waste detection on a single image.
class WasteDetectionResult {
  final bool wasteDetected;
  final List<String> wasteTypes;
  final String category;
  final String estimatedAmount;
  final int confidence;
  final String description;
  final String suggestedAction;

  WasteDetectionResult({
    required this.wasteDetected,
    required this.wasteTypes,
    required this.category,
    required this.estimatedAmount,
    required this.confidence,
    required this.description,
    required this.suggestedAction,
  });

  factory WasteDetectionResult.fromJson(Map<String, dynamic> json) {
    return WasteDetectionResult(
      wasteDetected: json['wasteDetected'] as bool? ?? false,
      wasteTypes: (json['wasteTypes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      category: json['category']?.toString() ?? 'Tidak diketahui',
      estimatedAmount: json['estimatedAmount']?.toString() ?? '-',
      confidence: (json['confidence'] as num?)?.toInt() ?? 0,
      description: json['description']?.toString() ?? '',
      suggestedAction: json['suggestedAction']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'wasteDetected': wasteDetected,
        'wasteTypes': wasteTypes,
        'category': category,
        'estimatedAmount': estimatedAmount,
        'confidence': confidence,
        'description': description,
        'suggestedAction': suggestedAction,
      };
}

/// Result of AI before/after cleanup verification.
class CleanupVerificationResult {
  final bool sameLocation;
  final int locationConfidence;
  final bool wasteRemoved;
  final int cleanupScore;
  final String summary;
  final List<String> removedWasteTypes;

  CleanupVerificationResult({
    required this.sameLocation,
    required this.locationConfidence,
    required this.wasteRemoved,
    required this.cleanupScore,
    required this.summary,
    required this.removedWasteTypes,
  });

  factory CleanupVerificationResult.fromJson(Map<String, dynamic> json) {
    return CleanupVerificationResult(
      sameLocation: json['sameLocation'] as bool? ?? false,
      locationConfidence: (json['locationConfidence'] as num?)?.toInt() ?? 0,
      wasteRemoved: json['wasteRemoved'] as bool? ?? false,
      cleanupScore: (json['cleanupScore'] as num?)?.toInt() ?? 0,
      summary: json['summary']?.toString() ?? '',
      removedWasteTypes: (json['removedWasteTypes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        'sameLocation': sameLocation,
        'locationConfidence': locationConfidence,
        'wasteRemoved': wasteRemoved,
        'cleanupScore': cleanupScore,
        'summary': summary,
        'removedWasteTypes': removedWasteTypes,
      };

  /// Overall pass: same location AND waste removed AND cleanup score >= 50
  bool get isVerified => sameLocation && wasteRemoved && cleanupScore >= 50;
}

/// Parses a JSON string from Gemini's text response.
/// Strips markdown code fences (```json ... ```) if present.
Map<String, dynamic>? parseJsonFromGemini(String text) {
  var cleaned = text.trim();

  // Remove markdown code fences
  if (cleaned.startsWith('```')) {
    cleaned = cleaned.replaceAll(RegExp(r'^```(?:json)?\s*'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s*```$'), '');
  }

  try {
    return json.decode(cleaned) as Map<String, dynamic>;
  } catch (_) {
    // Try to find a JSON object in the text
    final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(cleaned);
    if (jsonMatch != null) {
      try {
        return json.decode(jsonMatch.group(0)!) as Map<String, dynamic>;
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
