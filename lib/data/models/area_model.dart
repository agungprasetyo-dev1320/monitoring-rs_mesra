class AreaModel {
  final int id;
  final String kodeArea;
  final String namaArea;
  final String jenisArea;
  final String? lokasi;
  final String? deskripsi;
  final bool statusAktif;
  final String qrCodeData;

  const AreaModel({
    required this.id,
    required this.kodeArea,
    required this.namaArea,
    required this.jenisArea,
    this.lokasi,
    this.deskripsi,
    required this.statusAktif,
    required this.qrCodeData,
  });

  factory AreaModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) =>
        v is int ? v : int.tryParse(v.toString()) ?? 0;

    return AreaModel(
      id: toInt(json['id']),
      kodeArea: (json['kode_area'] as String?) ?? '',
      namaArea: (json['nama_area'] as String?) ?? '',
      jenisArea: (json['jenis_area'] as String?) ?? '',
      lokasi: json['lokasi'] as String?,
      deskripsi: json['deskripsi'] as String?,
      statusAktif: json['status_aktif'] == true || json['status_aktif'] == 1,
      qrCodeData: (json['qr_code_data'] as String?) ?? '',
    );
  }
}
