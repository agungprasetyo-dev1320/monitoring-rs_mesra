import 'user_model.dart';

class VerifikasiModel {
  final int id;
  final int idLaporan;
  final int idSupervisor;
  final String statusVerifikasi; // 'disetujui' | 'minta_revisi' | 'ditolak'
  final String? catatanVerifikasi;
  final DateTime waktuVerifikasi;
  final UserModel? supervisor;

  const VerifikasiModel({
    required this.id,
    required this.idLaporan,
    required this.idSupervisor,
    required this.statusVerifikasi,
    this.catatanVerifikasi,
    required this.waktuVerifikasi,
    this.supervisor,
  });

  factory VerifikasiModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) =>
        v is int ? v : int.tryParse(v.toString()) ?? 0;

    return VerifikasiModel(
      id: toInt(json['id']),
      idLaporan: toInt(json['id_laporan']),
      idSupervisor: toInt(json['id_supervisor']),
      statusVerifikasi: (json['status_verifikasi'] as String?) ?? '',
      catatanVerifikasi: json['catatan_verifikasi'] as String?,
      waktuVerifikasi: DateTime.parse(json['waktu_verifikasi'] as String),
      supervisor: json['supervisor'] != null
          ? UserModel.fromJson(json['supervisor'] as Map<String, dynamic>)
          : null,
    );
  }
}
