import 'package:shared_preferences/shared_preferences.dart';

/// Daftar URL kandidat yang akan dicoba otomatis.
const List<String> kBaseUrlCandidates = [
  'http://192.168.1.54/Kebersihan-RS-Mesra/public/api', // WiFi rumah teman
  'http://10.75.195.121/Kebersihan-RS-Mesra/public/api', // Hotspot HP
  'http://192.168.101.24/Kebersihan-RS-Mesra/public/api', // WiFi (101.x)
];

/// URL default (kandidat pertama)
const String kBaseUrlDefault = 'http://192.168.1.54/Kebersihan-RS-Mesra/public/api';

const String kBaseUrlKey = 'server_base_url';

const Duration kConnectTimeout = Duration(seconds: 10);
const Duration kReceiveTimeout = Duration(seconds: 60);

const String kTokenKey = 'auth_token';
const String kUserKey = 'auth_user';

/// Ambil base URL yang tersimpan, fallback ke default.
Future<String> getSavedBaseUrl() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString(kBaseUrlKey) ?? kBaseUrlDefault;
}

/// Simpan base URL pilihan.
Future<void> saveBaseUrl(String url) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(kBaseUrlKey, url);
}
