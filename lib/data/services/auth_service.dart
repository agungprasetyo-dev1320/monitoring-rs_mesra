import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/constants/api_constants.dart';
import '../models/user_model.dart';
import 'package:dio/dio.dart';

class AuthService {
  final _dio = ApiClient.instance.dio;
  final _storage = const FlutterSecureStorage();

  Future<({String token, UserModel user})> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post('/login', data: {
        'email': email,
        'password': password,
      });
      final token = response.data['token'] as String;
      final user = UserModel.fromJson(response.data['user'] as Map<String, dynamic>);
      await _storage.write(key: kTokenKey, value: token);
      await _storage.write(key: kUserKey, value: jsonEncode(user.toJson()));
      return (token: token, user: user);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post('/logout');
    } on DioException catch (e) {
      // Tetap hapus token lokal walau request gagal
      throw ApiException.fromDioError(e);
    } finally {
      await _storage.delete(key: kTokenKey);
      await _storage.delete(key: kUserKey);
    }
  }

  Future<UserModel?> getSavedUser() async {
    final raw = await _storage.read(key: kUserKey);
    if (raw == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: kTokenKey);
    return token != null;
  }

  Future<UserModel> me() async {
    try {
      final response = await _dio.get('/me');
      return UserModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
