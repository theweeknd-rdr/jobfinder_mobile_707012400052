class Lowongan {
  final int id;
  final String posisi;
  final String perusahaan;
  final String lokasiKerja;
  final String? deskripsi;
  final int? gaji;
  final String createdAt;

  const Lowongan({
    required this.id,
    required this.posisi,
    required this.perusahaan,
    required this.lokasiKerja,
    this.deskripsi,
    this.gaji,
    required this.createdAt,
  });

  factory Lowongan.fromJson(Map<String, dynamic> json) {
    return Lowongan(
      id: _parseInt(json['id']),
      posisi: json['posisi']?.toString() ?? '',
      perusahaan: json['perusahaan']?.toString() ?? '',
      lokasiKerja: json['lokasi_kerja']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
      gaji: _parseNullableInt(json['gaji']),
      createdAt: json['created_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'posisi': posisi,
      'perusahaan': perusahaan,
      'lokasi_kerja': lokasiKerja,
      'deskripsi': deskripsi,
      'gaji': gaji,
      'created_at': createdAt,
    };
  }

  factory Lowongan.fromMap(Map<String, dynamic> map) {
    return Lowongan(
      id: _parseInt(map['id']),
      posisi: map['posisi']?.toString() ?? '',
      perusahaan: map['perusahaan']?.toString() ?? '',
      lokasiKerja: map['lokasi_kerja']?.toString() ?? '',
      deskripsi: map['deskripsi']?.toString(),
      gaji: _parseNullableInt(map['gaji']),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'posisi': posisi,
      'perusahaan': perusahaan,
      'lokasi_kerja': lokasiKerja,
      'deskripsi': deskripsi,
      'gaji': gaji,
      'created_at': createdAt,
    };
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ??
        double.tryParse(value?.toString() ?? '')?.toInt() ??
        0;
  }

  static int? _parseNullableInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    final str = value.toString().trim();
    if (str.isEmpty) return null;
    return int.tryParse(str) ?? double.tryParse(str)?.toInt();
  }
}
