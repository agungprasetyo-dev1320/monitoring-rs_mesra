import 'dart:io';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/laporan_pekerjaan_model.dart';

class LaporanPekerjaanService {
  final _dio = ApiClient.instance.dio;

  /// Semua laporan — supervisor
  Future<List<LaporanPekerjaanModel>> getAll({String? statusVerifikasi}) async {
    try {
      final response = await _dio.get('/laporan-pekerjaan', queryParameters: {
        if (statusVerifikasi != null) 'status_verifikasi': statusVerifikasi,
      });
      final list = response.data['data'] as List<dynamic>;
      return list.map((e) => LaporanPekerjaanModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Laporan milik petugas yang login
  Future<List<LaporanPekerjaanModel>> getSaya() async {
    try {
      final response = await _dio.get('/laporan-pekerjaan/saya');
      final list = response.data['data'] as List<dynamic>;
      return list.map((e) => LaporanPekerjaanModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Edit catatan + tambah foto baru + hapus foto tertentu
  /// Hanya bisa jika status laporan masih 'menunggu'
  Future<LaporanPekerjaanModel> update({
    required int id,
    String? catatanPekerjaan,
    List<File>? fotoBaru,
    List<int>? hapusFotoIds,
  }) async {
    try {
      final formData = FormData();

      if (catatanPekerjaan != null) {
        formData.fields
            .add(MapEntry('catatan_pekerjaan', catatanPekerjaan));
      }

      if (hapusFotoIds != null) {
        for (final fotoId in hapusFotoIds) {
          formData.fields
              .add(MapEntry('hapus_foto_ids[]', fotoId.toString()));
        }
      }

      if (fotoBaru != null) {
        for (final file in fotoBaru) {
          final filename = file.path.split('/').last;
          formData.files.add(MapEntry(
            'foto_baru[]',
            await MultipartFile.fromFile(file.path, filename: filename),
          ));
        }
      }

      final response = await _dio.post(
        '/laporan-pekerjaan/$id',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return LaporanPekerjaanModel.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Hapus laporan — hanya jika status masih 'menunggu'
  Future<void> delete(int id) async {
    try {
      await _dio.delete('/laporan-pekerjaan/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Ambil detail satu laporan berdasarkan ID
  Future<LaporanPekerjaanModel> getById(int id) async {
    try {
      final response = await _dio.get('/laporan-pekerjaan/$id');
      return LaporanPekerjaanModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Submit laporan dengan upload foto (multipart)
  Future<LaporanPekerjaanModel> submit({
    required int idPenugasan,
    String? catatanPekerjaan,
    required List<File> fotoFiles,
  }) async {
    try {
      final formData = FormData();
      formData.fields.add(MapEntry('id_penugasan', idPenugasan.toString()));
      if (catatanPekerjaan != null) {
        formData.fields.add(MapEntry('catatan_pekerjaan', catatanPekerjaan));
      }
      for (final file in fotoFiles) {
        final filename = file.path.split('/').last;
        formData.files.add(MapEntry(
          'foto[]',
          await MultipartFile.fromFile(file.path, filename: filename),
        ));
      }

      final response = await _dio.post(
        '/laporan-pekerjaan',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return LaporanPekerjaanModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
