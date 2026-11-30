import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/lokasi.dart';
import '../models/warga.dart';

typedef WargaMap = Map<String, dynamic>;

class WargaService {
  final SupabaseClient _supabase = Supabase.instance.client;
  static const String _tableName = 'warga';
  static const String _bucketName = 'foto_warga';

  // Ambil semua data warga beserta relasi lokasi
  Future<List<Warga>> getAllWarga() async {
    final response = await _supabase
        .from(_tableName)
        .select('*, lokasi(*)')
        .order('created_at', ascending: false);

    return (response as List)
        .map((item) => Warga.fromJson(item as WargaMap))
        .toList();
  }

  Future<List<Lokasi>> getAllLokasi() async {
    final response = await _supabase
        .from('lokasi')
        .select()
        .order('nama_lokasi', ascending: true);

    return (response as List)
        .map((item) => Lokasi.fromJson(item as WargaMap))
        .toList();
  }

  // Tambah data warga baru
  Future<void> tambahWarga({
    required String nama,
    required String alamat,
    required String nomorTelepon,
    required int lokasiId,
    Uint8List? imageBytes,
    String? originalFileName,
  }) async {
    String? imageUrl;

    if (imageBytes != null && imageBytes.isNotEmpty) {
      imageUrl = await _uploadGambar(imageBytes, originalFileName ?? 'foto.jpg');
    }

    await _supabase.from(_tableName).insert({
      'nama': nama,
      'alamat': alamat,
      'nomor_telepon': nomorTelepon,
      'gambar': imageUrl,
      'lokasi_id': lokasiId,
    });
  }

  // Update data warga (upload foto baru & hapus foto lama jika diganti)
  Future<void> updateWarga({
    required String id,
    required String nama,
    required String alamat,
    required String nomorTelepon,
    required int lokasiId,
    Uint8List? imageBytes,
    String? originalFileName,
    String? oldImageUrl,
  }) async {
    String? imageUrl = oldImageUrl;

    if (imageBytes != null && imageBytes.isNotEmpty) {
      imageUrl = await _uploadGambar(imageBytes, originalFileName ?? 'foto.jpg');
      if (oldImageUrl != null && oldImageUrl.isNotEmpty) {
        await _hapusGambar(oldImageUrl);
      }
    }

    await _supabase.from(_tableName).update({
      'nama': nama,
      'alamat': alamat,
      'nomor_telepon': nomorTelepon,
      'gambar': imageUrl,
      'lokasi_id': lokasiId,
    }).eq('id', id);
  }

  // Hapus data warga beserta file fotonya di Storage
  Future<void> deleteWarga({
    required String id,
    String? imageUrl,
  }) async {
    await _supabase.from(_tableName).delete().eq('id', id);

    if (imageUrl != null && imageUrl.isNotEmpty) {
      await _hapusGambar(imageUrl);
    }
  }

  // Helper: Upload gambar ke bucket dan kembalikan Public URL
  Future<String> _uploadGambar(Uint8List bytes, String originalFileName) async {
    var ext = originalFileName.contains('.')
        ? originalFileName.split('.').last.toLowerCase()
        : 'jpg';
    if (ext.isEmpty || ext.length > 5) ext = 'jpg';

    final contentType =
        (ext == 'jpg' || ext == 'jpeg') ? 'image/jpeg' : 'image/$ext';
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _supabase.storage.from(_bucketName).uploadBinary(
          fileName,
          bytes,
          fileOptions: FileOptions(contentType: contentType),
        );

    return _supabase.storage.from(_bucketName).getPublicUrl(fileName);
  }

  // Helper: Hapus gambar dari bucket berdasarkan Public URL
  Future<void> _hapusGambar(String imageUrl) async {
    try {
      final uri = Uri.parse(imageUrl);
      final fileName = uri.pathSegments.last;
      await _supabase.storage.from(_bucketName).remove([fileName]);
    } catch (e) {
      // Abaikan jika file sudah tidak ada di bucket
    }
  }

  // ==========================================================
  // Ambil SATU data warga berdasarkan ID (untuk hasil scan QR)
  // ==========================================================
  Future<Warga?> getWargaById(String id) async {
    final response = await _supabase
        .from(_tableName)
        .select('*, lokasi(*)')
        .eq('id', id)
        .maybeSingle();

    if (response == null) return null;
    return Warga.fromJson(response);
  }

  // ==========================================================
  // Tambahan untuk Face Recognition
  // ==========================================================
  Future<void> simpanFaceEmbedding(
    String wargaId,
    List<double> embedding,
  ) async {
    await _supabase.from(_tableName).update({
      'face_embedding': embedding,
      'face_registered_at': DateTime.now().toIso8601String(),
    }).eq('id', wargaId);
  }

  Future<List<WargaMap>> getSemuaFaceEmbedding() async {
    final response = await _supabase
        .from(_tableName)
        .select('id, nama, gambar, face_embedding, lokasi(*)')
        .not('face_embedding', 'is', null);

    return List<WargaMap>.from(response);
  }

  Future<void> catatAbsensi(String wargaId, double similarityScore) async {
    await _supabase.from('log_absensi').insert({
      'warga_id': wargaId,
      'similarity_score': similarityScore,
    });
  }
}