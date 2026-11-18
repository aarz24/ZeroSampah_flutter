import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zerosampah_flutter/core/constants/waste_taxonomy.dart';
import 'package:zerosampah_flutter/core/supabase/scan_request_timing.dart';
import 'package:zerosampah_flutter/features/ai_chat/gemini_service.dart';
import 'package:zerosampah_flutter/features/ai_scan/scan_models.dart';

Map<String, dynamic> _item({
  String category = 'plastik_pet',
  Object? weight = 2.4,
}) => {
  'itemName': 'Botol PET',
  'categoryId': category,
  'estimatedWeightKg': weight,
  'sortingInstruction': 'Kosongkan dan keringkan botol.',
};

Map<String, dynamic> _result(List<Object?> items) => {
  'items': items,
  'confidence': 91,
  'summaryTip': 'Gunakan botol isi ulang.',
};

void main() {
  test(
    'live photo sends the optimized JPEG directly with the session token',
    () async {
      final bytes = img.encodeJpg(img.Image(width: 12, height: 12));
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://project.example.test',
        'sb_publishable_test',
        accessToken: () =>
            ScanRequestTiming.readToken(() async => 'test-session'),
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'mode': 'scan_sort',
              'result': _result([_item()]),
            }),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(client.dispose);
      final timing = ScanRequestTiming();
      final scan = await timing.run(
        () => GeminiService(
          client: client,
          apiKey: '',
        ).scanAndSort(XFile.fromData(bytes, mimeType: 'image/jpeg')),
      );
      expect(requests.single.url.path, '/functions/v1/ai-waste-scan');
      expect(requests.single.headers['content-type'], 'image/jpeg');
      expect(requests.single.headers['authorization'], 'Bearer test-session');
      expect(requests.single.bodyBytes, bytes);
      expect(scan.isFallback, isFalse);
      expect(scan.items.single.category, WasteStreamCategory.plastikPet);
      expect(timing.tokenStartMs, isNotNull);
      expect(timing.tokenEndMs, greaterThanOrEqualTo(timing.tokenStartMs!));
    },
  );
  test(
    'repeat detections share one category weight for pricing and ticket prefill',
    () {
      final scan = SmartSortScanResult.fromJson(
        _result([_item(weight: 0.025), _item(weight: 0.025)]),
      );
      expect(scan.weightsByCategory, {WasteStreamCategory.plastikPet: 0.05});
    },
  );
  test(
    'a disconnected scanner offers manual input for a valid image',
    () async {
      final photo = XFile.fromData(
        img.encodeJpg(img.Image(width: 1, height: 1)),
        mimeType: 'image/jpeg',
      );
      final scan = await GeminiService(apiKey: '').scanAndSort(photo);
      expect(scan.isFallback, isTrue);
      expect(scan.items, isEmpty);
      expect(scan.summaryTip, contains('Pemindai AI belum memberikan hasil'));
      expect(scan.summaryTip, contains('Pilih manual'));
    },
  );

  test('AI cannot supply prices, points, emissions, or sellability', () {
    final json = _result([
      {
        ..._item(),
        'estimatedRupiah': 999999999,
        'estimatedPoints': 999999999,
        'estimatedCo2eKg': 999999999,
        'isSellable': false,
        'pricePerKg': 999999999,
      },
      {..._item(category: 'residu_sachet', weight: 1), 'isSellable': true},
    ]);
    final scan = SmartSortScanResult.fromJson(json);
    expect(scan.isFallback, isFalse);
    expect(scan.items.first.estimatedRupiah, 7200);
    expect(scan.items.first.estimatedPoints, 48);
    expect(scan.items.first.isSellable, isTrue);
    expect(scan.items.last.isSellable, isFalse);
    expect(scan.items.last.estimatedRupiah, 0);
    expect(scan.totalEstimatedRupiah, 7200);
    expect(scan.totalEstimatedPoints, 48);
    expect(scan.totalEstimatedWeightKg, 3.4);
    expect(
      scan.totalEstimatedCo2eKg,
      closeTo(2.4 * WasteStreamCategory.plastikPet.co2eSavedPerKg, 1e-10),
    );
    expect(scan.sellableItemsCount, 1);
  });

  test(
    'raw, fenced, and prose-wrapped JSON preserve valid classifications',
    () {
      final encoded = jsonEncode(
        _result([
          {
            ..._item(),
            'sortingInstruction': 'Simpan dalam wadah bertanda "{PET}".',
          },
        ]),
      );
      for (final raw in [
        encoded,
        '\uFEFF$encoded',
        '```json\n$encoded\n```',
        'Berikut hasilnya:\n```JSON\n$encoded\n```\nSilakan periksa.',
        'Berikut hasilnya: $encoded. Selesai.',
      ]) {
        final scan = SmartSortScanResult.parse(raw);
        expect(scan.isFallback, isFalse);
        expect(scan.items.single.category, WasteStreamCategory.plastikPet);
        expect(scan.items.single.sortingInstruction, contains('"{PET}"'));
      }
    },
  );

  test(
    'missing fields use taxonomy instructions and zero weight for review',
    () {
      final scan = SmartSortScanResult.fromJson({
        'items': [
          {
            'categoryId': 'plastik_pet',
            'itemName': ' ',
            'sortingInstruction': null,
          },
        ],
      });
      final item = scan.items.single;
      expect(item.itemName, WasteStreamCategory.plastikPet.label);
      expect(
        item.sortingInstruction,
        WasteStreamCategory.plastikPet.handlingInstruction,
      );
      expect(item.estimatedWeightKg, 0);
      expect(scan.totalEstimatedRupiah, 0);
      expect(scan.totalEstimatedPoints, 0);
      expect(scan.totalEstimatedCo2eKg, 0);
      expect(scan.confidence, 0);
      expect(scan.needsManualReview, isTrue);
      expect(scan.summaryTip, isNotEmpty);
    },
  );

  test(
    'unknown categories are excluded instead of assigned economic value',
    () {
      final mixed = SmartSortScanResult.fromJson(
        _result([_item(), _item(category: 'gold'), 'not an item', null]),
      );
      expect(mixed.items, hasLength(1));
      expect(mixed.needsManualReview, isTrue);
      expect(mixed.totalEstimatedRupiah, 7200);
      final unknownOnly = SmartSortScanResult.fromJson(
        _result([_item(category: 'gold')]),
      );
      expect(unknownOnly.isFallback, isTrue);
      expect(unknownOnly.items, isEmpty);
    },
  );

  test('bad weights do not create positive financial estimates', () {
    for (final invalid in [
      null,
      -1,
      'no weight',
      'NaN',
      double.infinity,
      1001,
      1e50,
    ]) {
      final scan = SmartSortScanResult.fromJson(
        _result([_item(weight: invalid)]),
      );
      expect(scan.items.single.estimatedWeightKg, 0);
      expect(scan.totalEstimatedRupiah, 0);
      expect(scan.needsManualReview, isTrue);
    }
    final decimal = SmartSortScanResult.fromJson(
      _result([_item(weight: '0,25')]),
    );
    expect(decimal.totalEstimatedWeightKg, 0.25);
    expect(decimal.totalEstimatedRupiah, 750);
  });

  test(
    'confidence remains within 0-100 and malformed values require review',
    () {
      for (final (raw, expected) in [
        (-4, 0),
        (140, 100),
        ('89', 89),
        ('NaN', 0),
        (null, 0),
      ]) {
        final scan = SmartSortScanResult.fromJson({
          ..._result([_item()]),
          'confidence': raw,
        });
        expect(scan.confidence, expected);
        if (raw != '89') expect(scan.needsManualReview, isTrue);
      }
    },
  );

  test(
    'broken JSON yields an empty manual fallback rather than demo results',
    () {
      for (final raw in [
        '',
        'not JSON',
        '{"items": [',
        '[]',
        'null',
        '{"items": "invalid"}',
      ]) {
        final scan = SmartSortScanResult.parse(raw);
        expect(scan.isFallback, isTrue);
        expect(scan.isDemo, isFalse);
        expect(scan.items, isEmpty);
        expect(scan.totalEstimatedWeightKg, 0);
        expect(scan.totalEstimatedRupiah, 0);
        expect(scan.needsManualReview, isTrue);
        expect(scan.summaryTip, contains('manual'));
      }
    },
  );

  test('valid empty detection is distinct from malformed input', () {
    final scan = SmartSortScanResult.fromJson(_result([]));
    expect(scan.isFallback, isFalse);
    expect(scan.items, isEmpty);
  });

  test(
    'manual category correction recalculates estimates and instructions',
    () {
      final original = SmartSortScanResult.fromJson(
        _result([_item()]),
      ).items.single;
      final corrected = original.copyWith(
        category: WasteStreamCategory.b3Elektronik,
      );
      expect(corrected.estimatedWeightKg, 2.4);
      expect(corrected.estimatedRupiah, 0);
      expect(corrected.estimatedPoints, 0);
      expect(corrected.estimatedCo2eKg, 0);
      expect(
        corrected.sortingInstruction,
        WasteStreamCategory.b3Elektronik.handlingInstruction,
      );
      expect(original.estimatedRupiah, 7200);
    },
  );

  test('explicit demo is labeled and result items cannot be mutated', () {
    final scan = SmartSortScanResult.demo();
    expect(scan.isDemo, isTrue);
    expect(scan.isFallback, isFalse);
    expect(scan.items, hasLength(3));
    expect(scan.summaryTip, contains('simulasi'));
    expect(scan.totalEstimatedWeightKg, closeTo(2.4, 1e-10));
    expect(() => scan.items.clear(), throwsUnsupportedError);
  });

  test('direct item constructors reject invalid weights', () {
    for (final weight in [-1.0, double.nan, double.infinity, 1001.0]) {
      expect(
        () => DetectedWasteItem(
          itemName: 'Botol',
          category: WasteStreamCategory.plastikPet,
          estimatedWeightKg: weight,
        ),
        throwsArgumentError,
      );
    }
  });
}
