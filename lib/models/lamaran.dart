import 'lowongan.dart';
import 'user.dart';

class Lamaran {
  final int id;
  final int userId;
  final int lowonganId;
  final String deskripsiLamaran;
  final String? namaCv;
  final String? cvUrl;
  final Lowongan? lowongan;
  final User? user;
  final String createdAt;

  const Lamaran({
    required this.id,
    required this.userId,
    required this.lowonganId,
    required this.deskripsiLamaran,
    this.namaCv,
    this.cvUrl,
    this.lowongan,
    this.user,
    required this.createdAt,
  });

  factory Lamaran.fromJson(Map<String, dynamic> json) {
    final rawLowongan = json['lowongan'];
    final rawUser = json['user'];

    return Lamaran(
      id: _parseInt(json['id']),
      userId: _parseInt(json['user_id']),
      lowonganId: _parseInt(json['lowongan_id']),
      deskripsiLamaran: json['deskripsi_lamaran']?.toString() ?? '',
      namaCv: json['nama_cv']?.toString(),
      cvUrl: json['cv_url']?.toString(),
      lowongan: rawLowongan is Map<String, dynamic>
          ? Lowongan.fromJson(rawLowongan)
          : null,
      user: rawUser is Map<String, dynamic> ? User.fromJson(rawUser) : null,
      createdAt: json['created_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'lowongan_id': lowonganId,
      'deskripsi_lamaran': deskripsiLamaran,
      'nama_cv': namaCv,
      'cv_url': cvUrl,
      'lowongan': lowongan?.toJson(),
      'user': user?.toJson(),
      'created_at': createdAt,
    };
  }

  factory Lamaran.fromMap(Map<String, dynamic> map) {
    final lowonganId = _parseInt(map['lowongan_id']);
    final userId = _parseInt(map['user_id']);
    final posisi = map['lowongan_posisi']?.toString();
    final perusahaan = map['lowongan_perusahaan']?.toString();
    final userName = map['user_name']?.toString();

    return Lamaran(
      id: _parseInt(map['id']),
      userId: userId,
      lowonganId: lowonganId,
      deskripsiLamaran: map['deskripsi_lamaran']?.toString() ?? '',
      namaCv: map['nama_cv']?.toString(),
      cvUrl: map['cv_url']?.toString(),
      lowongan: (posisi != null || perusahaan != null)
          ? Lowongan(
              id: lowonganId,
              posisi: posisi ?? '',
              perusahaan: perusahaan ?? '',
              lokasiKerja: '',
              createdAt: '',
            )
          : null,
      user: userName != null
          ? User(
              id: userId,
              name: userName,
              email: '',
              role: 'pelamar',
            )
          : null,
      createdAt: map['created_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'lowongan_id': lowonganId,
      'deskripsi_lamaran': deskripsiLamaran,
      'nama_cv': namaCv,
      'cv_url': cvUrl,
      'lowongan_posisi': lowongan?.posisi,
      'lowongan_perusahaan': lowongan?.perusahaan,
      'user_name': user?.name,
      'created_at': createdAt,
    };
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
