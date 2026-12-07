import 'package:flutter/foundation.dart';
import '../data/models/penugasan_model.dart';
import '../data/services/penugasan_service.dart';
import '../core/network/api_exception.dart';

class PenugasanProvider extends ChangeNotifier {
  final _service = PenugasanService();

  List<PenugasanModel> _penugasanList = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<PenugasanModel> get penugasanList => _penugasanList;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadAll({String? status, String? tanggal}) async {
    _setLoading(true);
    try {
      _penugasanList = await _service.getAll(status: status, tanggal: tanggal);
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadSaya() async {
    _setLoading(true);
    try {
      _penugasanList = await _service.getSaya();
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> create({
    required int idPetugas,
    required int idArea,
    required String tanggalTugas,
    required String jamMulaiRencana,
    required String jamSelesaiRencana,
    String? instruksi,
  }) async {
    _setLoading(true);
    try {
      await _service.create(
        idPetugas: idPetugas,
        idArea: idArea,
        tanggalTugas: tanggalTugas,
        jamMulaiRencana: jamMulaiRencana,
        jamSelesaiRencana: jamSelesaiRencana,
        instruksi: instruksi,
      );
      _errorMessage = null;
      // Reload list supaya data terbaru muncul
      _penugasanList = await _service.getAll();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
