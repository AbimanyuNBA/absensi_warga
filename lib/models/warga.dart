import 'dart:convert';
import 'lokasi.dart';

class Warga {
  final String? id;
  final String nama;
  final String alamat;
  final String noTelp;
  final String? gambar;
  final int? lokasiId;
  final Lokasi? lokasi;

  Warga({
    this.id,
    required this.nama,
    required this.alamat,
    required this.noTelp,
    this.gambar,
    this.lokasiId,
    this.lokasi,
  });

factory Warga.fromJson(Map<String, dynamic> json) {
    return Warga(
      id: json['id']?.toString(),
      nama: (json['nama'] ?? '-') as String,
      alamat: (json['alamat'] ?? '-') as String,
      // Cek 'no_telp' terlebih dahulu, jika null cek 'nomor_telepon'
      noTelp: (json['no_telp'] ?? json['nomor_telepon'] ?? '-') as String,
      gambar: json['gambar'] as String?,
      lokasiId: json['lokasi_id'] as int?,
      lokasi: json['lokasi'] != null
          ? Lokasi.fromJson(json['lokasi'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nama': nama,
      'alamat': alamat,
      'no_telp': noTelp,
      'gambar': gambar,
      'lokasi_id': lokasiId,
    };
  }

  String toQrString() {
    return jsonEncode({'warga_id': id});
  }

  static String? parseQrString(String rawValue) {
    try {
      final data = jsonDecode(rawValue);
      if (data is Map<String, dynamic> && data['warga_id'] != null) {
        return data['warga_id'] as String;
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}