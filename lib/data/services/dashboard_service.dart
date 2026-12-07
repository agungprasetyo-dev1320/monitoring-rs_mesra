import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';

class DashboardService {
  final _dio = ApiClient.instance.dio;

  Future<Map<String, dynamic>> getPenugasanHariIni() async {
    try {
      final response = await _dio.get('/dashboard/penugasan-hari-ini');
      return response.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> getLaporanAreaKotor() async {
    try {
      final response = await _dio.get('/dashboard/laporan-area-kotor');
      return response.data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
