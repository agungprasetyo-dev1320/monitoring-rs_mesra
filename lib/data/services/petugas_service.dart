import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../models/user_model.dart';

class PetugasService {
  final _dio = ApiClient.instance.dio;

  /// Daftar semua petugas (aktif & nonaktif) — supervisor
  Future<List<UserModel>> getAll() async {
    try {
      final response = await _dio.get('/petugas');
      final list = response.data['data'] as List<dynamic>;
      return list
          .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Tambah petugas baru
  Future<UserModel> create({
    required String namaLengkap,
    required String email,
    required String password,
    String? nomorTelepon,
  }) async {
    try {
      final response = await _dio.post('/petugas', data: {
        'nama_lengkap': namaLengkap,
        'email': email,
        'password': password,
        if (nomorTelepon != null) 'nomor_telepon': nomorTelepon,
      });
      return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Edit data petugas
  Future<UserModel> update({
    required int id,
    required String namaLengkap,
    required String email,
    String? nomorTelepon,
  }) async {
    try {
      final response = await _dio.put('/petugas/$id', data: {
        'nama_lengkap': namaLengkap,
        'email': email,
        if (nomorTelepon != null) 'nomor_telepon': nomorTelepon,
      });
      return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Aktifkan / nonaktifkan petugas
  Future<void> toggleStatus(int id, bool statusAktif) async {
    try {
      await _dio.patch('/petugas/$id/status', data: {
        'status_aktif': statusAktif,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Hapus petugas
  Future<void> delete(int id) async {
    try {
      await _dio.delete('/petugas/$id');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
