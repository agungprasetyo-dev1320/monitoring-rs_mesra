import 'package:flutter/foundation.dart';
import '../data/services/dashboard_service.dart';
import '../core/network/api_exception.dart';

class DashboardProvider extends ChangeNotifier {
  final _service = DashboardService();

  Map<String, dynamic>? _penugasanData;
  Map<String, dynamic>? _laporanAreaKotorData;
  bool _isLoading = false;
  String? _errorMessage;

  Map<String, dynamic>? get penugasanData => _penugasanData;
  Map<String, dynamic>? get laporanAreaKotorData => _laporanAreaKotorData;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.getPenugasanHariIni(),
        _service.getLaporanAreaKotor(),
      ]);
      _penugasanData = results[0];
      _laporanAreaKotorData = results[1];
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
