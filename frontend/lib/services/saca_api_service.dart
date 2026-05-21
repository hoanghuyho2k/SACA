import 'package:dio/dio.dart';

import '../features/results/models/triage_api_result.dart';

class SacaApiService {
  SacaApiService()
      : _dio = Dio(
          BaseOptions(
            // Chrome/macOS:
            baseUrl: 'http://localhost:8000',
            // Android emulator:
            // baseUrl: 'http://10.0.2.2:8000',
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
            headers: {'Content-Type': 'application/json'},
          ),
        );

  final Dio _dio;

  Future<TriageApiResult> finalAssessment(Map<String, dynamic> payload) async {
    final response = await _dio.post('/final_assessment', data: payload);
    return TriageApiResult.fromJson(response.data as Map<String, dynamic>);
  }
}