import 'dart:io';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/laporan_area_kotor_model.dart';

class LaporanAreaKotorService {
  final _dio = ApiClient.instance.dio;

  /// Semua laporan area kotor — supervisor
  Future<List<LaporanAreaKotorModel>> getAll() async {
    try {
      final response = await _dio.get('/laporan-area-kotor');
      final list = response.data['data'] as List<dynamic>;
      return list
          .map((e) => LaporanAreaKotorModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Laporan yang relevan untuk petugas yang login
  /// (dibuat sendiri ATAU di-assign supervisor)
  Future<List<LaporanAreaKotorModel>> getSaya() async {
    try {
      final response = await _dio.get('/laporan-area-kotor/saya');
      final list = response.data['data'] as List<dynamic>;
      return list
          .map((e) => LaporanAreaKotorModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<LaporanAreaKotorModel> getById(int id) async {
    try {
      final response = await _dio.get('/laporan-area-kotor/$id');
      return LaporanAreaKotorModel.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Buat laporan area kotor — supervisor atau petugas.
  /// [idPetugasDitugaskan] hanya relevan untuk supervisor.
  Future<LaporanAreaKotorModel> laporkan({
    required int idArea,
    required String deskripsiKondisi,
    required File foto,
    required String prioritas,
    int? idPetugasDitugaskan,
  }) async {
    try {
      final filename = foto.path.split(RegExp(r'[/\\]')).last;
      final formData = FormData.fromMap({
        'id_area': idArea.toString(),
        'deskripsi_kondisi': deskripsiKondisi,
        'prioritas': prioritas,
        'foto': await MultipartFile.fromFile(foto.path, filename: filename),
        if (idPetugasDitugaskan != null)
          'id_petugas_ditugaskan': idPetugasDitugaskan.toString(),
      });

      final response = await _dio.post(
        '/laporan-area-kotor',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return LaporanAreaKotorModel.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Assign petugas ke laporan — hanya supervisor.
  Future<LaporanAreaKotorModel> assignPetugas({
    required int id,
    required int idPetugasDitugaskan,
  }) async {
    try {
      final response = await _dio.patch(
        '/laporan-area-kotor/$id/assign',
        data: {'id_petugas_ditugaskan': idPetugasDitugaskan},
      );
      return LaporanAreaKotorModel.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Kirim foto hasil bersih — hanya petugas yang ditugaskan.
  Future<LaporanAreaKotorModel> kirimFotoBersih({
    required int id,
    required File fotoBersih,
  }) async {
    try {
      final filename = fotoBersih.path.split(RegExp(r'[/\\]')).last;
      final formData = FormData.fromMap({
        'foto_bersih':
            await MultipartFile.fromFile(fotoBersih.path, filename: filename),
      });

      final response = await _dio.post(
        '/laporan-area-kotor/$id/foto-bersih',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return LaporanAreaKotorModel.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Update status — hanya supervisor.
  Future<LaporanAreaKotorModel> updateStatus({
    required int id,
    required String statusTindakLanjut,
  }) async {
    try {
      final response = await _dio.patch(
        '/laporan-area-kotor/$id/status',
        data: {'status_tindak_lanjut': statusTindakLanjut},
      );
      return LaporanAreaKotorModel.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
