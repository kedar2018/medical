import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

const String _webBaseUrl = '/medical/api';
const String _nonWebDefaultBaseUrl = 'http://10.0.2.2/medical/api';

/// API base URL.
/// - Web: relative path works when app is hosted under `/medical/` alongside the API.
/// - Mobile/desktop: must be an absolute URL; default uses Android emulator loopback.
/// Override with `--dart-define=API_BASE_URL=https://your-domain.com/medical/api`.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: kIsWeb ? _webBaseUrl : _nonWebDefaultBaseUrl,
);

/// Allow self-signed/invalid TLS certificates (dev only).
/// Enable with `--dart-define=ALLOW_SELF_SIGNED=true`.
const bool allowSelfSigned = bool.fromEnvironment('ALLOW_SELF_SIGNED');

class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  static ApiClient create() {
    debugPrint('API base URL: $apiBaseUrl');
    final dio = Dio(
      BaseOptions(
        baseUrl: apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(seconds: 20),
        headers: const {
          'Accept': 'application/json',
        },
      ),
    );

    if (!kIsWeb && allowSelfSigned) {
      final baseUri = Uri.tryParse(apiBaseUrl);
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
    return ApiClient(dio);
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
