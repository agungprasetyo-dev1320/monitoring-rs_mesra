import 'area_model.dart';
import 'user_model.dart';

class LaporanAreaKotorModel {
  final int id;
  final int idArea;
  final int idPelapor;
  final String peranPelapor; // 'supervisor' | 'petugas'
  final int? idPenugasanTerkait;
  final int? idPetugasDitugaskan;
  final String deskripsiKondisi;
  final String pathFoto;
  final String? fotoUrl;
  final String? pathFotoBersih;
  final String? fotoBersihUrl;
  final DateTime? waktuFotoBersih;
  final String prioritas; // 'rendah' | 'normal' | 'tinggi'
  final String statusTindakLanjut; // 'baru' | 'diproses' | 'selesai'
  final DateTime waktuLapor;
  final String? catatanTindakLanjut;
  final DateTime? updatedStatusAt;
  final AreaModel? area;
  final UserModel? pelapor;
  final UserModel? petugasDitugaskan;

  const LaporanAreaKotorModel({
    required this.id,
    required this.idArea,
    required this.idPelapor,
    required this.peranPelapor,
    this.idPenugasanTerkait,
    this.idPetugasDitugaskan,
    required this.deskripsiKondisi,
    required this.pathFoto,
    this.fotoUrl,
    this.pathFotoBersih,
    this.fotoBersihUrl,
    this.waktuFotoBersih,
    required this.prioritas,
    required this.statusTindakLanjut,
    required this.waktuLapor,
    this.catatanTindakLanjut,
    this.updatedStatusAt,
    this.area,
    this.pelapor,
    this.petugasDitugaskan,
  });

  bool get sudahAdaFotoBersih => pathFotoBersih != null && pathFotoBersih!.isNotEmpty;
  bool get dariSupervisor => peranPelapor == 'supervisor';
  bool get perluFotoBersih =>
      idPetugasDitugaskan != null && statusTindakLanjut != 'selesai';

  factory LaporanAreaKotorModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) =>
        v is int ? v : int.tryParse(v.toString()) ?? 0;

    int? toIntNull(dynamic v) {
      if (v == null) return null;
      return v is int ? v : int.tryParse(v.toString());
    }

    return LaporanAreaKotorModel(
      id: toInt(json['id']),
      idArea: toInt(json['id_area']),
      idPelapor: toInt(json['id_pelapor']),
      peranPelapor: (json['peran_pelapor'] as String?) ?? 'petugas',
      idPenugasanTerkait: toIntNull(json['id_penugasan_terkait']),
      idPetugasDitugaskan: toIntNull(json['id_petugas_ditugaskan']),
      deskripsiKondisi: (json['deskripsi_kondisi'] as String?) ?? '',
      pathFoto: (json['path_foto'] as String?) ?? '',
      fotoUrl: json['foto_url'] as String?,
      pathFotoBersih: json['path_foto_bersih'] as String?,
      fotoBersihUrl: json['foto_bersih_url'] as String?,
      waktuFotoBersih: json['waktu_foto_bersih'] != null
          ? DateTime.parse(json['waktu_foto_bersih'] as String)
          : null,
      prioritas: (json['prioritas'] as String?) ?? 'normal',
      statusTindakLanjut: (json['status_tindak_lanjut'] as String?) ?? 'baru',
      waktuLapor: DateTime.parse(json['waktu_lapor'] as String),
      catatanTindakLanjut: json['catatan_tindak_lanjut'] as String?,
      updatedStatusAt: json['updated_status_at'] != null
          ? DateTime.parse(json['updated_status_at'] as String)
          : null,
      area: json['area'] != null
          ? AreaModel.fromJson(json['area'] as Map<String, dynamic>)
          : null,
      pelapor: json['pelapor'] != null
          ? UserModel.fromJson(json['pelapor'] as Map<String, dynamic>)
          : null,
      petugasDitugaskan: json['petugas_ditugaskan'] != null
          ? UserModel.fromJson(json['petugas_ditugaskan'] as Map<String, dynamic>)
          : null,
    );
  }
}
