import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/penugasan_model.dart';

class PenugasanService {
  final _dio = ApiClient.instance.dio;

  /// Semua penugasan — supervisor, support filter ?status= & ?tanggal=
  Future<List<PenugasanModel>> getAll({String? status, String? tanggal}) async {
    try {
      final response = await _dio.get('/penugasan', queryParameters: {
        if (status != null) 'status': status,
        if (tanggal != null) 'tanggal': tanggal,
      });
      final list = response.data['data'] as List<dynamic>;
      return list.map((e) => PenugasanModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Penugasan milik petugas yang login
  Future<List<PenugasanModel>> getSaya() async {
    try {
      final response = await _dio.get('/penugasan/saya');
      final list = response.data['data'] as List<dynamic>;
      return list.map((e) => PenugasanModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<PenugasanModel> getById(int id) async {
    try {
      final response = await _dio.get('/penugasan/$id');
      return PenugasanModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Buat penugasan baru — hanya supervisor.
  /// Throws [ApiException] jika gagal (validasi, duplikat, dll).
  Future<void> create({
    required int idPetugas,
    required int idArea,
    required String tanggalTugas,
    required String jamMulaiRencana,
    required String jamSelesaiRencana,
    String? instruksi,
  }) async {
    try {
      await _dio.post('/penugasan', data: {
        'id_petugas': idPetugas,
        'id_area': idArea,
        'tanggal_tugas': tanggalTugas,
        'jam_mulai_rencana': jamMulaiRencana,
        'jam_selesai_rencana': jamSelesaiRencana,
        if (instruksi != null) 'instruksi': instruksi,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Edit jam penugasan — hanya supervisor, hanya status 'dijadwalkan'.
  Future<void> updateJam({
    required int id,
    required String jamMulaiRencana,
    required String jamSelesaiRencana,
  }) async {
    try {
      await _dio.put('/penugasan/$id', data: {
        'jam_mulai_rencana': jamMulaiRencana,
        'jam_selesai_rencana': jamSelesaiRencana,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Hapus penugasan — hanya supervisor, hanya status 'dijadwalkan'.
  Future<void> delete(int id) async {
    try {
      await _dio.delete('/penugasan/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
