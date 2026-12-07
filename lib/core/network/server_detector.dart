import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import 'api_client.dart';

/// Coba semua URL kandidat secara paralel.
/// Return URL pertama yang berhasil merespons (race condition).
/// Timeout keseluruhan 6 detik.
Future<String?> detectActiveServer() async {
  // Gunakan Completer-style race: return segera saat ada yang berhasil
  final futures = kBaseUrlCandidates
      .map((url) => _probe(url).then((ok) => ok ? url : null))
      .toList();

  // Coba satu per satu dengan delay kecil agar tidak bersamaan persis
  String? found;
  final results = await Future.wait(futures, eagerError: false);
  for (final r in results) {
    if (r != null) {
      found = r;
      break;
    }
  }
  return found;
}

/// Probe satu URL — anggap berhasil kalau dapat respons apapun dalam 5 detik.
Future<bool> _probe(String baseUrl) async {
  try {
    final dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      headers: {'Accept': 'application/json'},
    ));
    await dio.get('/me');
    return true;
  } on DioException catch (e) {
    // 401/403/422 = server hidup, hanya butuh auth
    final code = e.response?.statusCode;
    if (code != null && code >= 400 && code < 500) {
      return true;
    }
    return false;
  } catch (_) {
    return false;
  }
}

/// Auto-detect lalu langsung set ke ApiClient.
/// Dipanggil di main() dan saat login.
Future<String?> autoDetectAndSetServer() async {
  final url = await detectActiveServer();
  if (url != null) {
    await ApiClient.instance.setBaseUrl(url);
  }
  return url;
}
