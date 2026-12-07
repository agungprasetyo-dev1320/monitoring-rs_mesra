import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import '../constants/api_constants.dart';

class ApiClient {
  ApiClient._();

  static final ApiClient _instance = ApiClient._();
  static ApiClient get instance => _instance;

  final _storage = const FlutterSecureStorage();

  // Satu Dio instance yang dipakai seluruh app — TIDAK diganti, hanya di-update
  final Dio dio = Dio(
    BaseOptions(
      baseUrl: kBaseUrlDefault,
      connectTimeout: kConnectTimeout,
      receiveTimeout: kReceiveTimeout,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  String get currentBaseUrl => dio.options.baseUrl;

  /// Panggil saat app start — load URL tersimpan ke dio yang sudah ada.
  Future<void> init() async {
    final savedUrl = await getSavedBaseUrl();
    dio.options.baseUrl = savedUrl;
    _setupInterceptors();
  }

  /// Ganti base URL secara dinamis — update langsung di object dio yang sama.
  Future<void> setBaseUrl(String url) async {
    await saveBaseUrl(url);
    dio.options.baseUrl = url;
  }

  void _setupInterceptors() {
    // Hindari duplikat interceptor
    dio.interceptors.clear();

    // Interceptor: inject Bearer token otomatis
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: kTokenKey);
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          handler.next(error);
        },
      ),
    );

    // Log request/response di debug mode
    dio.interceptors.add(PrettyDioLogger(
      requestHeader: true,
      requestBody: true,
      responseBody: true,
      compact: true,
    ));
  }
}
