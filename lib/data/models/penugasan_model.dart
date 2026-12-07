import 'area_model.dart';
import 'user_model.dart';

class PenugasanModel {
  final int id;
  final int idPetugas;
  final int idArea;
  final int idPembuat;
  final DateTime tanggalTugas;
  final String jamMulaiRencana;
  final String jamSelesaiRencana;
  final String? instruksi;
  final String statusPenugasan; // 'dijadwalkan' | 'dikerjakan' | 'selesai'
  final UserModel? petugas;
  final AreaModel? area;

  const PenugasanModel({
    required this.id,
    required this.idPetugas,
    required this.idArea,
    required this.idPembuat,
    required this.tanggalTugas,
    required this.jamMulaiRencana,
    required this.jamSelesaiRencana,
    this.instruksi,
    required this.statusPenugasan,
    this.petugas,
    this.area,
  });

  factory PenugasanModel.fromJson(Map<String, dynamic> json) {
    // Potong detik dari jam jika ada — "07:00:00" → "07:00"
    String trimJam(String jam) =>
        jam.length > 5 ? jam.substring(0, 5) : jam;

    // Terima int atau String angka
    int toInt(dynamic v) =>
        v is int ? v : int.tryParse(v.toString()) ?? 0;

    return PenugasanModel(
      id: toInt(json['id']),
      idPetugas: toInt(json['id_petugas']),
      idArea: toInt(json['id_area']),
      idPembuat: toInt(json['id_pembuat']),
      tanggalTugas: DateTime.parse(json['tanggal_tugas'] as String),
      jamMulaiRencana: trimJam((json['jam_mulai_rencana'] as String?) ?? ''),
      jamSelesaiRencana: trimJam((json['jam_selesai_rencana'] as String?) ?? ''),
      instruksi: json['instruksi'] as String?,
      statusPenugasan: (json['status_penugasan'] as String?) ?? 'dijadwalkan',
      petugas: json['petugas'] != null
          ? UserModel.fromJson(json['petugas'] as Map<String, dynamic>)
          : null,
      area: json['area'] != null
          ? AreaModel.fromJson(json['area'] as Map<String, dynamic>)
          : null,
    );
  }
}
