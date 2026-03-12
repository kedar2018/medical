import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

// Primary API (PostgREST) — products, orders, etc.
const String _webBaseUrl = '/medical/api';
const String _nonWebDefaultBaseUrl = 'http://134.199.178.17/medical/api';

// AI search API.
const String _webOpenAiBaseUrl = '/medical_openai';
const String _nonWebOpenAiDefaultBaseUrl = 'http://134.199.178.17/medical_openai';

/// API base URL.
/// - Web: relative path so it works over HTTP or HTTPS without mixed-content errors.
/// - Mobile/desktop: default points to http://134.199.178.17/medical/api.
/// Override with `--dart-define=API_BASE_URL=https://your-domain.com/medical/api`.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: kIsWeb ? _webBaseUrl : _nonWebDefaultBaseUrl,
);

/// AI Search base URL (OpenAI bridge).
const String openAiBaseUrl = String.fromEnvironment(
  'OPENAI_API_BASE_URL',
  defaultValue: kIsWeb ? _webOpenAiBaseUrl : _nonWebOpenAiDefaultBaseUrl,
);

/// Allow self-signed/invalid TLS certificates (dev only).
/// Enable with `--dart-define=ALLOW_SELF_SIGNED=true`.
const bool allowSelfSigned = bool.fromEnvironment('ALLOW_SELF_SIGNED');

class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  static ApiClient create() {
    return ApiClient(_buildDio(apiBaseUrl));
  }

  /// Separate client for AI search so it can hit /medical_openai independently.
  static ApiClient createOpenAi() {
    return ApiClient(_buildDio(openAiBaseUrl));
  }

  static Dio _buildDio(String baseUrl) {
    debugPrint('API base URL: $baseUrl');
    final dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      headers: const {
        'Accept': 'application/json',
      },
    ));

    if (!kIsWeb && allowSelfSigned) {
      final baseUri = Uri.tryParse(baseUrl);
      final adapter = IOHttpClientAdapter();
      adapter.onHttpClientCreate = (client) {
        client.badCertificateCallback = (cert, host, port) {
          if (baseUri == null) return false;
          return host == baseUri.host;
        };
        return client;
      };
      dio.httpClientAdapter = adapter;
      debugPrint('Self-signed certificates are allowed for host: ${baseUri?.host}');
    }
    return dio;
  }

  Future<List<dynamic>> getList(String path,
      {Map<String, dynamic>? query}) async {
    final response = await _dio.get(path, queryParameters: query);
    return response.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> postJson(String path, dynamic data,
      {Map<String, dynamic>? query}) async {
    final response = await _dio.post(
      path,
      data: data,
      queryParameters: query,
      options: Options(headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Prefer': 'return=representation',
      }),
    );
    return response.data is List
        ? (response.data as List).first as Map<String, dynamic>
        : response.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> postJsonList(String path, dynamic data,
      {Map<String, dynamic>? query}) async {
    final response = await _dio.post(
      path,
      data: data,
      queryParameters: query,
      options: Options(headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Prefer': 'return=representation',
      }),
    );
    return response.data as List<dynamic>;
  }

  Future<List<dynamic>> patchJson(String path, dynamic data,
      {Map<String, dynamic>? query}) async {
    final response = await _dio.patch(
      path,
      data: data,
      queryParameters: query,
      options: Options(headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Prefer': 'return=representation',
      }),
    );
    return response.data as List<dynamic>;
  }

  Future<List<dynamic>> deleteJson(String path,
      {Map<String, dynamic>? query}) async {
    final response = await _dio.delete(
      path,
      queryParameters: query,
      options: Options(headers: const {
        'Accept': 'application/json',
        'Prefer': 'return=representation',
      }),
    );
    return response.data is List
        ? response.data as List<dynamic>
        : [response.data];
  }
}
