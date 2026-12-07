import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/laporan_pekerjaan_model.dart';
import '../models/verifikasi_model.dart';

class VerifikasiService {
  final _dio = ApiClient.instance.dio;

  /// Daftar laporan yang belum diverifikasi
  Future<List<LaporanPekerjaanModel>> getPendingLaporan() async {
    try {
      final response = await _dio.get('/verifikasi');
      final list = response.data['data'] as List<dynamic>;
      return list.map((e) => LaporanPekerjaanModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Riwayat laporan yang sudah diverifikasi
  /// [tanggal] format 'yyyy-MM-dd', [bulan] 1-12, [tahun] 4 digit
  Future<List<LaporanPekerjaanModel>> getRiwayat({
    String? tanggal,
    int? bulan,
    int? tahun,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (tanggal != null) {
        params['tanggal'] = tanggal;
      } else {
        if (bulan != null) params['bulan'] = bulan;
        if (tahun != null) params['tahun'] = tahun;
      }
      final response =
          await _dio.get('/verifikasi/riwayat', queryParameters: params);
      final list = response.data['data'] as List<dynamic>;
      return list
          .map((e) =>
              LaporanPekerjaanModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Submit verifikasi
  Future<VerifikasiModel> submit({
    required int idLaporan,
    required String statusVerifikasi, // 'disetujui' | 'minta_revisi' | 'ditolak'
    String? catatanVerifikasi,
  }) async {
    try {
      final response = await _dio.post('/verifikasi/$idLaporan', data: {
        'status_verifikasi': statusVerifikasi,
        if (catatanVerifikasi != null) 'catatan_verifikasi': catatanVerifikasi,
      });
      return VerifikasiModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
