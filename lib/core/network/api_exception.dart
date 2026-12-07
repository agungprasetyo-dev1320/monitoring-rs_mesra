import 'package:dio/dio.dart';

/// Mewakili error dari API atau network.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  const ApiException({
    required this.message,
    this.statusCode,
    this.errors,
  });

  factory ApiException.fromDioError(DioException error) {
    final response = error.response;

    if (response != null) {
      final data = response.data;
      final message = (data is Map && data['message'] != null)
          ? data['message'] as String
          : 'Terjadi kesalahan server.';
      final errors =
          (data is Map && data['errors'] != null) ? Map<String, dynamic>.from(data['errors'] as Map) : null;
      return ApiException(
        message: message,
        statusCode: response.statusCode,
        errors: errors,
      );
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return const ApiException(message: 'Koneksi timeout. Periksa jaringan Anda.');
      case DioExceptionType.connectionError:
        return const ApiException(message: 'Tidak dapat terhubung ke server.');
      default:
        return ApiException(message: error.message ?? 'Terjadi kesalahan tidak diketahui.');
    }
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}
