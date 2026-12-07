class UserModel {
  final int id;
  final String namaLengkap;
  final String email;
  final String peran; // 'petugas' | 'supervisor' | 'manajemen'
  final String? nomorTelepon;
  final bool statusAktif;

  const UserModel({
    required this.id,
    required this.namaLengkap,
    required this.email,
    required this.peran,
    this.nomorTelepon,
    required this.statusAktif,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) =>
        v is int ? v : int.tryParse(v.toString()) ?? 0;

    return UserModel(
      id: toInt(json['id']),
      namaLengkap: (json['nama_lengkap'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      peran: (json['peran'] as String?) ?? 'petugas',
      nomorTelepon: json['nomor_telepon'] as String?,
      statusAktif: json['status_aktif'] == true || json['status_aktif'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama_lengkap': namaLengkap,
        'email': email,
        'peran': peran,
        'nomor_telepon': nomorTelepon,
        'status_aktif': statusAktif,
      };
}
