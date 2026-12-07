import 'foto_laporan_model.dart';
import 'penugasan_model.dart';
import 'user_model.dart';
import 'verifikasi_model.dart';

class LaporanPekerjaanModel {
  final int id;
  final int idPenugasan;
  final int idPetugas;
  final DateTime waktuLapor;
  final String? catatanPekerjaan;
  final String statusLaporan; // 'menunggu' | 'minta_revisi' | 'disetujui' | 'ditolak'
  final List<FotoLaporanModel> foto;
  final PenugasanModel? penugasan;
  final UserModel? petugas;
  final VerifikasiModel? verifikasi;

  const LaporanPekerjaanModel({
    required this.id,
    required this.idPenugasan,
    required this.idPetugas,
    required this.waktuLapor,
    this.catatanPekerjaan,
    required this.statusLaporan,
    required this.foto,
    this.penugasan,
    this.petugas,
    this.verifikasi,
  });

  factory LaporanPekerjaanModel.fromJson(Map<String, dynamic> json) {
    // Helper: terima int atau String angka
    int toInt(dynamic v) =>
        v is int ? v : int.tryParse(v.toString()) ?? 0;

    return LaporanPekerjaanModel(
      id: toInt(json['id']),
      idPenugasan: toInt(json['id_penugasan']),
      idPetugas: toInt(json['id_petugas']),
      waktuLapor: DateTime.parse(json['waktu_lapor'] as String),
      catatanPekerjaan: json['catatan_pekerjaan'] as String?,
      statusLaporan: (json['status_laporan'] as String?) ?? 'menunggu',
      foto: (json['foto'] as List<dynamic>? ?? [])
          .map((f) => FotoLaporanModel.fromJson(f as Map<String, dynamic>))
          .toList(),
      penugasan: json['penugasan'] != null
          ? PenugasanModel.fromJson(json['penugasan'] as Map<String, dynamic>)
          : null,
      petugas: json['petugas'] != null
          ? UserModel.fromJson(json['petugas'] as Map<String, dynamic>)
          : null,
      verifikasi: json['verifikasi'] != null
          ? VerifikasiModel.fromJson(json['verifikasi'] as Map<String, dynamic>)
          : null,
    );
  }
}
