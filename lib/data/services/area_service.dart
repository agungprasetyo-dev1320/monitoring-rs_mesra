import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/area_model.dart';

class AreaService {
  final _dio = ApiClient.instance.dio;

  /// Semua area (aktif & nonaktif) — supervisor
  Future<List<AreaModel>> getAll() async {
    try {
      final response = await _dio.get('/areas');
      final list = response.data['data'] as List<dynamic>;
      return list.map((e) => AreaModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Hanya area aktif — petugas & supervisor
  Future<List<AreaModel>> getAktif() async {
    try {
      final response = await _dio.get('/areas/list/aktif');
      final list = response.data['data'] as List<dynamic>;
      return list.map((e) => AreaModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AreaModel> getById(int id) async {
    try {
      final response = await _dio.get('/areas/$id');
      return AreaModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AreaModel> create({
    required String kodeArea,
    required String namaArea,
    required String jenisArea,
    String? lokasi,
    String? deskripsi,
  }) async {
    try {
      final response = await _dio.post('/areas', data: {
        'kode_area': kodeArea,
        'nama_area': namaArea,
        'jenis_area': jenisArea,
        if (lokasi != null) 'lokasi': lokasi,
        if (deskripsi != null) 'deskripsi': deskripsi,
      });
      return AreaModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AreaModel> update({
    required int id,
    required String kodeArea,
    required String namaArea,
    required String jenisArea,
    String? lokasi,
    String? deskripsi,
  }) async {
    try {
      final response = await _dio.put('/areas/$id', data: {
        'kode_area': kodeArea,
        'nama_area': namaArea,
        'jenis_area': jenisArea,
        if (lokasi != null) 'lokasi': lokasi,
        if (deskripsi != null) 'deskripsi': deskripsi,
      });
      return AreaModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AreaModel> toggleStatus(int id) async {
    try {
      final response = await _dio.patch('/areas/$id/status');
      return AreaModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Scan QR — kembalikan detail area berdasarkan qr_code_data
  Future<Map<String, dynamic>> scanQr(String kode) async {
    try {
      final response = await _dio.get('/areas/qrscan/$kode');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<Map<String, dynamic>> getQrCode(int id) async {
    try {
      final response = await _dio.get('/areas/$id/qrcode');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
