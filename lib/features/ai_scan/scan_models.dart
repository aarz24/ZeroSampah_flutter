import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/constants/waste_taxonomy.dart';

const _manualFallbackTip =
    'Hasil foto belum dapat dikenali dengan aman. Pilih kategori secara manual '
    'atau ambil foto yang lebih jelas. Berat dan nilai akhir ditentukan operator.';
const _defaultSummaryTip =
    'Pisahkan sampah sesuai jenisnya dan utamakan penggunaan ulang. '
    'Berat dari foto hanya perkiraan; operator akan menimbang saat setoran.';

/// An AI weight is a rough estimate for one photograph, never a verified mass.
/// Reject oversized inputs rather than allowing an untrusted AI response to
/// produce arbitrary financial estimates.
const maxScanEstimatedWeightKg = 1000.0;

@immutable
class DetectedWasteItem {
  DetectedWasteItem({
    required String itemName,
    required this.category,
    required this.estimatedWeightKg,
    String? sortingInstruction,
  }) : itemName = itemName.trim().isEmpty ? category.label : itemName.trim(),
       sortingInstruction = sortingInstruction?.trim().isNotEmpty == true
           ? sortingInstruction!.trim()
           : category.handlingInstruction {
    if (!estimatedWeightKg.isFinite ||
        estimatedWeightKg < 0 ||
        estimatedWeightKg > maxScanEstimatedWeightKg) {
      throw ArgumentError.value(
        estimatedWeightKg,
        'estimatedWeightKg',
        'Estimasi berat harus antara 0 dan 1000 kg',
      );
    }
  }

  final String itemName;
  final WasteStreamCategory category;
  final double estimatedWeightKg;
  final String sortingInstruction;

  String get spokenDescription => itemName == category.label
      ? '$itemName. $sortingInstruction'
      : '$itemName. ${category.label}. $sortingInstruction';

  bool get isSellable => category.defaultPricePerKg > 0;
  WasteImpact get _impact => category.calculateImpact(estimatedWeightKg);
  int get estimatedRupiah => _impact.rupiah;
  int get estimatedPoints => _impact.points;
  double get estimatedCo2eKg => _impact.co2eKg;

  DetectedWasteItem copyWith({
    String? itemName,
    WasteStreamCategory? category,
    double? estimatedWeightKg,
    String? sortingInstruction,
  }) => DetectedWasteItem(
    itemName: itemName ?? this.itemName,
    category: category ?? this.category,
    estimatedWeightKg: estimatedWeightKg ?? this.estimatedWeightKg,
    // A category correction must not keep the previous category's instruction.
    sortingInstruction:
        sortingInstruction ??
        (category != null && category != this.category
            ? category.handlingInstruction
            : this.sortingInstruction),
  );

  Map<String, Object> toJson() => {
    'itemName': itemName,
    'categoryId': category.id,
    'estimatedWeightKg': estimatedWeightKg,
    'sortingInstruction': sortingInstruction,
  };
}

@immutable
class SmartSortScanResult {
  SmartSortScanResult({
    required List<DetectedWasteItem> items,
    required int confidence,
    required String summaryTip,
    this.isFallback = false,
    this.isDemo = false,
    bool needsManualReview = false,
  }) : items = List.unmodifiable(items),
       confidence = confidence.clamp(0, 100),
       summaryTip = summaryTip.trim().isNotEmpty
           ? summaryTip.trim()
           : _defaultSummaryTip,
       needsManualReview =
           needsManualReview ||
           isFallback ||
           items.any((item) => item.estimatedWeightKg == 0);

  final List<DetectedWasteItem> items;
  final int confidence;
  final String summaryTip;

  /// Fallback is deliberately empty. It must never invent detections from a
  /// failed request; callers can offer manual selection or explicit demo data.
  final bool isFallback;
  final bool isDemo;
  final bool needsManualReview;

  double get totalEstimatedWeightKg =>
      items.fold(0.0, (total, item) => total + item.estimatedWeightKg);
  int get totalEstimatedRupiah =>
      items.fold(0, (total, item) => total + item.estimatedRupiah);
  int get totalEstimatedPoints =>
      items.fold(0, (total, item) => total + item.estimatedPoints);
  double get totalEstimatedCo2eKg =>
      items.fold(0.0, (total, item) => total + item.estimatedCo2eKg);
  int get sellableItemsCount => items.where((item) => item.isSellable).length;

  Map<WasteStreamCategory, double> get weightsByCategory {
    final weights = <WasteStreamCategory, double>{};
    for (final item in items) {
      weights[item.category] =
          (weights[item.category] ?? 0) + item.estimatedWeightKg;
    }
    return weights;
  }

  factory SmartSortScanResult.fallback({String? summaryTip}) =>
      SmartSortScanResult(
        items: const [],
        confidence: 0,
        summaryTip: summaryTip?.trim().isNotEmpty == true
            ? summaryTip!
            : _manualFallbackTip,
        isFallback: true,
      );

  /// Parses the structured AI object. Financial/emission fields are ignored.
  /// Invalid categories are skipped; an invalid weight stays zero until a user
  /// corrects it, instead of assigning an invented default amount.
  factory SmartSortScanResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) return SmartSortScanResult.fallback();

    var needsReview = rawItems.length > 100;
    final items = <DetectedWasteItem>[];
    for (final rawItem in rawItems.take(100)) {
      if (rawItem is! Map) {
        needsReview = true;
        continue;
      }
      final categoryId = _text(rawItem['categoryId'] ?? rawItem['category_id']);
      final category = WasteStreamCategory.tryFromId(categoryId);
      if (category == null) {
        needsReview = true;
        continue;
      }
      final rawWeight = _number(
        rawItem['estimatedWeightKg'] ?? rawItem['estimated_weight_kg'],
      );
      final weight =
          rawWeight != null &&
              rawWeight >= 0 &&
              rawWeight <= maxScanEstimatedWeightKg
          ? rawWeight
          : 0.0;
      final name = _text(rawItem['itemName'] ?? rawItem['item_name']);
      final instruction = _text(
        rawItem['sortingInstruction'] ?? rawItem['sorting_instruction'],
      );
      if (weight == 0 || name.isEmpty || instruction.isEmpty) {
        needsReview = true;
      }
      items.add(
        DetectedWasteItem(
          itemName: name,
          category: category,
          estimatedWeightKg: weight,
          sortingInstruction: instruction,
        ),
      );
    }

    // A valid empty list can mean no waste detected. A wholly invalid list is
    // an unusable classification and must present the manual fallback.
    if (rawItems.isNotEmpty && items.isEmpty) {
      return SmartSortScanResult.fallback();
    }
    final rawConfidence = _number(json['confidence']);
    if (rawConfidence == null || rawConfidence < 0 || rawConfidence > 100) {
      needsReview = true;
    }
    final confidence = rawConfidence?.clamp(0, 100).round() ?? 0;
    return SmartSortScanResult(
      items: items,
      confidence: confidence,
      summaryTip: _text(json['summaryTip'] ?? json['summary_tip']),
      needsManualReview: needsReview,
    );
  }

  /// Accepts raw JSON, JSON inside a Markdown fence, or an object surrounded by
  /// prose. Malformed/truncated responses result in an explicit manual fallback.
  factory SmartSortScanResult.parse(String raw) {
    if (raw.length > 1024 * 1024) return SmartSortScanResult.fallback();
    final text = raw.replaceFirst(RegExp(r'^\uFEFF'), '').trim();
    if (text.isEmpty) return SmartSortScanResult.fallback();

    final candidates = <String>[text];
    final fenced = RegExp(
      r'```(?:json)?\s*([\s\S]*?)```',
      caseSensitive: false,
    );
    for (final match in fenced.allMatches(text)) {
      candidates.add(match.group(1)!.trim());
    }
    final object = _firstJsonObject(text);
    if (object != null) candidates.add(object);

    for (final candidate in candidates) {
      try {
        final decoded = jsonDecode(candidate);
        if (decoded is Map<String, dynamic>) {
          return SmartSortScanResult.fromJson(decoded);
        }
      } on FormatException {
        // Try the fenced/object candidate, then fall back without fabricating.
      }
    }
    return SmartSortScanResult.fallback();
  }

  /// Explicit fixture for the "Coba Sampel Demo" action, never an error result.
  factory SmartSortScanResult.demo() => SmartSortScanResult(
    items: [
      DetectedWasteItem(
        itemName: 'Botol Air Mineral PET',
        category: WasteStreamCategory.plastikPet,
        estimatedWeightKg: 0.4,
      ),
      DetectedWasteItem(
        itemName: 'Sisa Nasi dan Sayur',
        category: WasteStreamCategory.organikSisaMakanan,
        estimatedWeightKg: 1.95,
      ),
      DetectedWasteItem(
        itemName: 'Bungkus Kopi Sachet',
        category: WasteStreamCategory.residuSachet,
        estimatedWeightKg: 0.05,
      ),
    ],
    confidence: 94,
    summaryTip:
        'Contoh simulasi, bukan hasil analisis foto. '
        'Bawa botol isi ulang dan pilih produk tanpa sachet sekali pakai.',
    isDemo: true,
  );

  SmartSortScanResult copyWith({
    List<DetectedWasteItem>? items,
    int? confidence,
    String? summaryTip,
    bool? isFallback,
    bool? isDemo,
    bool? needsManualReview,
  }) => SmartSortScanResult(
    items: items ?? this.items,
    confidence: confidence ?? this.confidence,
    summaryTip: summaryTip ?? this.summaryTip,
    isFallback: isFallback ?? this.isFallback,
    isDemo: isDemo ?? this.isDemo,
    needsManualReview: needsManualReview ?? this.needsManualReview,
  );
}

String _text(Object? value) => value is String ? value.trim() : '';

double? _number(Object? value) {
  final number = value is num
      ? value.toDouble()
      : value is String
      ? double.tryParse(value.trim().replaceAll(',', '.'))
      : null;
  return number?.isFinite == true ? number : null;
}

/// Track quotes and escapes so braces in an instruction do not truncate JSON.
String? _firstJsonObject(String text) {
  final start = text.indexOf('{');
  if (start < 0) return null;
  var depth = 0;
  var inString = false;
  var escaped = false;
  for (var index = start; index < text.length; index++) {
    final character = text[index];
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (character == '\\') {
        escaped = true;
      } else if (character == '"') {
        inString = false;
      }
    } else if (character == '"') {
      inString = true;
    } else if (character == '{') {
      depth++;
    } else if (character == '}') {
      depth--;
      if (depth == 0) return text.substring(start, index + 1);
    }
  }
  return null;
}
