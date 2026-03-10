import 'package:dio/dio.dart';

const String apiBaseUrl = '/medical/api';

class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  static ApiClient create() {
    final dio = Dio(
      BaseOptions(
        baseUrl: apiBaseUrl,
        headers: const {
          'Accept': 'application/json',
        },
      ),
    );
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
