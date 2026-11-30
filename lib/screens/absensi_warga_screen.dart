import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import '../services/warga_service.dart';
import '../services/face_service.dart';

class AbsensiWajahScreen extends StatefulWidget {
  const AbsensiWajahScreen({super.key});

  @override
  State<AbsensiWajahScreen> createState() => _AbsensiWajahScreenState();
}

class _AbsensiWajahScreenState extends State<AbsensiWajahScreen> {
  final WargaService _wargaService = WargaService();
  final FaceService _faceService = FaceService();

  CameraController? _cameraController;
  bool _kameraSiap = false;
  bool _sedangMemproses = false;
  String? _errorInisialisasi;

  @override
  void initState() {
    super.initState();
    _inisialisasi();
  }

  Future<void> _inisialisasi() async {
    try {
      await _faceService.loadModel().timeout(
            const Duration(seconds: 30),
            onTimeout: () =>
                throw Exception('Model AI terlalu lama dimuat (timeout 30 detik)'),
          );

      final daftarKamera = await availableCameras().timeout(
        const Duration(seconds: 10),
        onTimeout: () =>
            throw Exception('Gagal mendeteksi kamera (timeout)'),
      );

      if (daftarKamera.isEmpty) {
        throw Exception('Tidak ada kamera terdeteksi di device ini');
      }

      // Pilih kamera depan kalau ada, kalau tidak pakai kamera pertama
      final kamera = daftarKamera.firstWhere(
        (k) => k.lensDirection == CameraLensDirection.front,
        orElse: () => daftarKamera.first,
      );

      _cameraController = CameraController(
        kamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize().timeout(
            const Duration(seconds: 15),
            onTimeout: () =>
                throw Exception('Kamera terlalu lama untuk siap (timeout)'),
          );

      if (mounted) setState(() => _kameraSiap = true);
    } catch (e) {
      if (mounted) setState(() => _errorInisialisasi = e.toString());
    }
  }

  Future<void> _ambilDanVerifikasi() async {
    if (_cameraController == null || _sedangMemproses) return;
    setState(() => _sedangMemproses = true);

    try {
      // 1. Ambil foto dari kamera
      final XFile foto = await _cameraController!.takePicture();
      final Uint8List bytes = await foto.readAsBytes();
      final gambar = img.decodeImage(bytes);
      if (gambar == null) throw Exception('Gagal membaca hasil foto');

      // 2. Deteksi wajah di foto
      final wajah = await _faceService.deteksiWajah(bytes);
      if (wajah == null) {
        _tampilkanHasil(
          cocok: false,
          pesan: 'Tidak ada wajah terdeteksi. Coba lagi.',
        );
        return;
      }

      // 3. Generate embedding dari wajah yang terdeteksi
      final wajahCrop = _faceService.cropWajah(gambar, wajah);
      final embeddingBaru = _faceService.generateEmbedding(wajahCrop);

      // 4. Ambil semua data warga yang sudah punya embedding, cari yang paling mirip
      final daftarWarga = await _wargaService.getSemuaFaceEmbedding();

      String? namaTercocok;
      String? idTercocok;
      String? fotoTercocok;
      double skorTertinggi = 0;

      for (final data in daftarWarga) {
        final embeddingTersimpan = List<double>.from(
          data['face_embedding'] as List,
        );
        final skor = _faceService.hitungKemiripan(
          embeddingBaru,
          embeddingTersimpan,
        );
        if (skor > skorTertinggi) {
          skorTertinggi = skor;
          namaTercocok = data['nama'] as String;
          idTercocok = data['id'] as String;
          fotoTercocok = data['gambar'] as String?;
        }
      }

      // 5. Cek apakah kemiripannya lolos ambang batas
      if (idTercocok != null && _faceService.apakahMirip(skorTertinggi)) {
        await _wargaService.catatAbsensi(idTercocok, skorTertinggi);
        _tampilkanHasil(
          cocok: true,
          nama: namaTercocok,
          foto: fotoTercocok,
          skor: skorTertinggi,
        );
      } else {
        _tampilkanHasil(
          cocok: false,
          pesan: 'Wajah tidak dikenali (kemiripan tertinggi: '
              '${(skorTertinggi * 100).toStringAsFixed(1)}%)',
        );
      }
    } catch (e) {
      _tampilkanHasil(cocok: false, pesan: 'Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => _sedangMemproses = false);
    }
  }

  void _tampilkanHasil({
    required bool cocok,
    String? nama,
    String? foto,
    double? skor,
    String? pesan,
  }) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              cocok ? Icons.check_circle : Icons.cancel,
              color: cocok ? Colors.green : Colors.red,
            ),
            const SizedBox(width: 8),
            Text(cocok ? 'Wajah Dikenali' : 'Tidak Dikenali'),
          ],
        ),
        content: cocok
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (foto != null)
                    CircleAvatar(
                      radius: 40,
                      backgroundImage: NetworkImage(foto),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    nama ?? '',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Kemiripan: ${(skor! * 100).toStringAsFixed(1)}%'),
                  const SizedBox(height: 4),
                  const Text(
                    'Absensi tercatat ✅',
                    style: TextStyle(color: Colors.green, fontSize: 12),
                  ),
                ],
              )
            : Text(pesan ?? ''),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Absensi / Verifikasi Wajah')),
      body: _errorInisialisasi != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Gagal menyiapkan kamera/model:\n$_errorInisialisasi',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() => _errorInisialisasi = null);
                        _inisialisasi();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : !_kameraSiap
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Menyiapkan model AI & kamera...',
                          style: TextStyle(fontSize: 13)),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Expanded(child: CameraPreview(_cameraController!)),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed:
                              _sedangMemproses ? null : _ambilDanVerifikasi,
                          icon: _sedangMemproses
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.face),
                          label: Text(
                            _sedangMemproses
                                ? 'Memproses...'
                                : 'Verifikasi Wajah',
                          ),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}