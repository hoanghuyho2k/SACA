import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../features/results/models/triage_api_result.dart';

class SacaApiService {
  SacaApiService()
      : _dio = Dio(
          BaseOptions(
            baseUrl: _resolveBaseUrl(),
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
            headers: {'Content-Type': 'application/json'},
          ),
        );

  final Dio _dio;

  static String _resolveBaseUrl() {
    const configuredUrl = String.fromEnvironment('SACA_API_BASE_URL');
    if (configuredUrl.isNotEmpty) {
      return configuredUrl;
    }

    // A same-origin deployment serves the Flutter app and API from one host.
    if (kIsWeb) {
      return Uri.base.origin;
    }

    // Android emulators reach the host machine through 10.0.2.2.
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }

    return 'http://localhost:8000';
  }

  Future<TriageApiResult> finalAssessment(Map<String, dynamic> payload) async {
    final response = await _dio.post('/final_assessment', data: payload);
    return TriageApiResult.fromJson(response.data as Map<String, dynamic>);
  }
}
