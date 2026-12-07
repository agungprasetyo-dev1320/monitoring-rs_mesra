class FotoLaporanModel {
  final int id;
  final int idLaporan;
  final String pathFoto;
  final String? url;
  final String? keteranganFoto;
  final DateTime waktuUnggah;

  const FotoLaporanModel({
    required this.id,
    required this.idLaporan,
    required this.pathFoto,
    this.url,
    this.keteranganFoto,
    required this.waktuUnggah,
  });

  factory FotoLaporanModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) =>
        v is int ? v : int.tryParse(v.toString()) ?? 0;

    return FotoLaporanModel(
      id: toInt(json['id']),
      idLaporan: toInt(json['id_laporan']),
      pathFoto: (json['path_foto'] as String?) ?? '',
      url: json['url'] as String?,
      keteranganFoto: json['keterangan_foto'] as String?,
      waktuUnggah: json['waktu_unggah'] != null
          ? DateTime.parse(json['waktu_unggah'] as String)
          : DateTime.now(),
    );
  }
}
