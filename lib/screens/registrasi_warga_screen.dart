import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import '../models/warga.dart';
import '../services/warga_service.dart';
import '../services/face_service.dart';

class RegistrasiWajahScreen extends StatefulWidget {
  const RegistrasiWajahScreen({super.key});

  @override
  State<RegistrasiWajahScreen> createState() => _RegistrasiWajahScreenState();
}

class _RegistrasiWajahScreenState extends State<RegistrasiWajahScreen> {
  final WargaService _wargaService = WargaService();
  final FaceService _faceService = FaceService();

  late Future<List<Warga>> _futureWarga;
  final Set<String> _sedangDiproses = {};
  final Map<String, String> _statusPerWarga = {}; // id -> 'sukses' / 'gagal'

  bool _modelSiap = false;
  String? _errorModel;

  @override
  void initState() {
    super.initState();
    _muatData();
    _muatModel();
  }

  Future<void> _muatModel() async {
    try {
      await _faceService.loadModel().timeout(const Duration(seconds: 30));
      if (mounted) setState(() => _modelSiap = true);
    } catch (e) {
      if (mounted) setState(() => _errorModel = e.toString());
    }
  }

  void _muatData() {
    setState(() {
      _futureWarga = _wargaService.getAllWarga();
    });
  }

  Future<void> _registrasiWajah(Warga warga) async {
    if (!_modelSiap) {
      _tampilkanPesan('Model AI masih dimuat, tunggu sebentar...');
      return;
    }
    if (warga.gambar == null) {
      _tampilkanPesan('${warga.nama} belum punya foto');
      return;
    }

    setState(() => _sedangDiproses.add(warga.id!));

    try {
      // 1. Download foto dari Supabase Storage (dengan retry otomatis)
      final response = await _downloadDenganRetry(warga.gambar!);
      final gambar = img.decodeImage(response.bodyBytes);
      if (gambar == null) throw Exception('Gagal membaca gambar');

      // 2. Deteksi wajah di foto
      final wajah = await _faceService.deteksiWajah(response.bodyBytes);
      if (wajah == null) {
        throw Exception('Tidak ada wajah terdeteksi di foto ini');
      }

      // 3. Crop area wajah, generate embedding
      final wajahCrop = _faceService.cropWajah(gambar, wajah);
      final embedding = _faceService.generateEmbedding(wajahCrop);

      // 4. Simpan embedding ke Supabase
      await _wargaService.simpanFaceEmbedding(warga.id!, embedding);

      setState(() => _statusPerWarga[warga.id!] = 'sukses');
    } catch (e) {
      setState(() => _statusPerWarga[warga.id!] = 'gagal');
      _tampilkanPesan('Gagal registrasi ${warga.nama}: $e');
    } finally {
      setState(() => _sedangDiproses.remove(warga.id!));
    }
  }

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<http.Response> _downloadDenganRetry(String url) async {
    const maksimalPercobaan = 3;
    Exception? errorTerakhir;

    for (int percobaan = 1; percobaan <= maksimalPercobaan; percobaan++) {
      try {
        final response = await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 20));
        if (response.statusCode == 200) return response;
        throw Exception('Server merespons status ${response.statusCode}');
      } catch (e) {
        errorTerakhir = e is Exception ? e : Exception(e.toString());
        if (percobaan < maksimalPercobaan) {
          await Future.delayed(Duration(seconds: percobaan));
        }
      }
    }
    throw errorTerakhir ?? Exception('Gagal download setelah beberapa percobaan');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrasi Wajah')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.blue[50],
            child: const Text(
              'Proses ini membaca foto yang sudah ada di data warga, '
              'mendeteksi wajahnya, lalu menyimpan "sidik jari wajah" '
              '(embedding) ke Supabase untuk dipakai saat verifikasi nanti.',
              style: TextStyle(fontSize: 13),
            ),
          ),
          if (_errorModel != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.red[50],
              child: Text(
                'Gagal memuat model AI: $_errorModel',
                style: TextStyle(fontSize: 12, color: Colors.red[900]),
              ),
            )
          else if (!_modelSiap)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.amber[50],
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Text('Memuat model AI, mohon tunggu...',
                      style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
          Expanded(
            child: FutureBuilder<List<Warga>>(
              future: _futureWarga,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final daftarWarga = snapshot.data ?? [];
                if (daftarWarga.isEmpty) {
                  return const Center(child: Text('Belum ada data warga'));
                }
                return SingleChildScrollView(
                  child: Column(
                    children: daftarWarga.map((warga) {
                      final sedangProses = _sedangDiproses.contains(warga.id);
                      final status = _statusPerWarga[warga.id];

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: warga.gambar != null
                              ? NetworkImage(warga.gambar!)
                              : null,
                          child: warga.gambar == null
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        title: Text(warga.nama),
                        subtitle: Text(
                          status == 'sukses'
                              ? '✅ Wajah berhasil diregistrasi'
                              : status == 'gagal'
                                  ? '❌ Gagal, coba lagi'
                                  : 'Belum diregistrasi',
                        ),
                        trailing: sedangProses
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : ElevatedButton(
                                onPressed: () => _registrasiWajah(warga),
                                child: const Text('Proses'),
                              ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}