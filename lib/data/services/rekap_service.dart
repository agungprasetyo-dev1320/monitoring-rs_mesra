import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';

class RekapService {
  final _dio = ApiClient.instance.dio;

  Future<Map<String, dynamic>> getRingkasan({
    required String dari,
    required String sampai,
  }) async {
    try {
      final response = await _dio.get('/rekap/ringkasan', queryParameters: {
        'dari': dari,
        'sampai': sampai,
      });
      return response.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> getPerArea({
    required String dari,
    required String sampai,
  }) async {
    try {
      final response = await _dio.get('/rekap/per-area', queryParameters: {
        'dari': dari,
        'sampai': sampai,
      });
      return response.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> getRiwayat({
    required String dari,
    required String sampai,
  }) async {
    try {
      final response = await _dio.get('/rekap/riwayat', queryParameters: {
        'dari': dari,
        'sampai': sampai,
      });
      return response.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
