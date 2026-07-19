import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';

final reportServiceProvider = Provider((ref) {
  return ReportService(ref.watch(dioProvider));
});

class ReportService {
  final Dio _dio;

  ReportService(this._dio);

  Future<void> submitReport({
    required String userId,
    required String location,
    required String wasteType,
    required String amount,
    required String imageUrl,
    String? afterImageUrl,
    Map<String, dynamic>? verificationResult,
  }) async {
    try {
      final data = <String, dynamic>{
        'userId': userId,
        'location': location,
        'wasteType': wasteType,
        'amount': amount,
        'imageUrl': imageUrl,
        'verificationResult': verificationResult,
      };
      if (afterImageUrl != null) {
        data['afterImageUrl'] = afterImageUrl;
      }

      // Images (base64) can be large, so allow extra time for upload + processing.
      final response = await _dio.post(
        '/api/reports',
        data: data,
        options: Options(
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Failed to submit report: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to submit report: $e');
    }
  }

  Future<List<Report>> getReports() async {
    try {
      final response = await _dio.get('/api/reports');
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        return data.map((json) => Report.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load reports');
      }
    } catch (e) {
      throw Exception('Failed to load reports: $e');
    }
  }
}

class Report {
  final int id;
  final String location;
  final String wasteType;
  final String amount;
  final String status;
  final String? imageUrl;

  Report({
    required this.id,
    required this.location,
    required this.wasteType,
    required this.amount,
    required this.status,
    this.imageUrl,
  });

  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      id: json['id'],
      location: json['location'],
      wasteType: json['wasteType'],
      amount: json['amount'],
      status: json['status'],
      imageUrl: json['imageUrl'],
    );
  }
}
