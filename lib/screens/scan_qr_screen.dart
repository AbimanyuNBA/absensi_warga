import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/warga.dart';
import '../services/warga_service.dart';

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final MobileScannerController _controller = MobileScannerController();
  final WargaService _service = WargaService();
  bool _sudahDiproses = false; // supaya tidak dobel-proses hasil scan yang sama

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_sudahDiproses) return; // cegah proses dobel dari hasil scan yang sama

    final barcode = capture.barcodes.firstOrNull;
    final rawValue = barcode?.rawValue;
    if (rawValue == null) return;

    final wargaId = Warga.parseQrString(rawValue);

    setState(() => _sudahDiproses = true);
    _controller.stop(); // hentikan kamera sementara diproses

    if (wargaId == null) {
      _tampilkanTidakDikenali(rawValue);
      return;
    }

    // Tampilkan loading sementara ambil data terbaru dari Supabase
    _tampilkanLoading();

    try {
      final warga = await _service.getWargaById(wargaId);
      if (!mounted) return;
      Navigator.pop(context); // tutup dialog loading

      if (warga == null) {
        _tampilkanTidakDitemukan();
      } else {
        _tampilkanHasil(warga);
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // tutup dialog loading
      _tampilkanError(e.toString());
    }
  }

  void _tampilkanLoading() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              CircularProgressIndicator(color: Color(0xFF256FA3)),
              SizedBox(height: 16),
              Text(
                'Mengambil data dari Supabase...',
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _tampilkanHasil(Warga warga) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 320,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header berwarna dengan foto profil bulat
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 28,
                    horizontal: 20,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF4A90D9), Color(0xFF256FA3)],
                    ),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: warga.gambar != null
                              ? Image.network(
                                  warga.gambar!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _fotoKosong(),
                                )
                              : _fotoKosong(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        warga.nama,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.verified,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Data terverifikasi',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Daftar informasi dengan ikon
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Column(
                    children: [
                      _baris(Icons.home_rounded, 'Alamat', warga.alamat),
                      const Divider(height: 20),
                      _baris(Icons.call_rounded, 'No. Telepon', warga.noTelp),
                      const Divider(height: 20),
                      _baris(
                        Icons.location_on_rounded,
                        'Lokasi',
                        warga.lokasi?.namaLokasi ?? '-',
                      ),
                    ],
                  ),
                ),

                // Tombol aksi
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            setState(() => _sudahDiproses = false);
                            _controller.start();
                          },
                          icon: const Icon(Icons.qr_code_scanner, size: 18),
                          label: const Text('Scan Lagi'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Selesai'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fotoKosong() {
    return Container(
      color: Colors.white,
      child: const Icon(Icons.person, size: 48, color: Color(0xFF4A90D9)),
    );
  }

  void _tampilkanTidakDitemukan() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Data Tidak Ditemukan'),
        content: const Text(
          'ID pada QR ini valid, tapi datanya sudah tidak ada di Supabase '
          '(mungkin sudah dihapus).',
        ),
        actions: [_tombolScanLagi(ctx)],
      ),
    );
  }

  void _tampilkanTidakDikenali(String rawValue) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('QR Tidak Dikenali'),
        content: Text(
          'QR ini bukan berasal dari aplikasi Data Warga.\n\nIsi mentah:\n$rawValue',
        ),
        actions: [_tombolScanLagi(ctx)],
      ),
    );
  }

  void _tampilkanError(String pesan) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Terjadi Kesalahan'),
        content: Text('Gagal mengambil data: $pesan'),
        actions: [_tombolScanLagi(ctx)],
      ),
    );
  }

  Widget _tombolScanLagi(BuildContext ctx) {
    return TextButton(
      onPressed: () {
        Navigator.pop(ctx);
        setState(() => _sudahDiproses = false);
        _controller.start();
      },
      child: const Text('Scan Lagi'),
    );
  }

  Widget _baris(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF4A90D9).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF256FA3)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sudutBidik({
    double? top,
    double? bottom,
    double? left,
    double? right,
  }) {
    final adaAtas = top != null;
    final adaKiri = left != null;
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: Border(
            top: adaAtas
                ? const BorderSide(color: Color(0xFF4A90D9), width: 4)
                : BorderSide.none,
            bottom: !adaAtas
                ? const BorderSide(color: Color(0xFF4A90D9), width: 4)
                : BorderSide.none,
            left: adaKiri
                ? const BorderSide(color: Color(0xFF4A90D9), width: 4)
                : BorderSide.none,
            right: !adaKiri
                ? const BorderSide(color: Color(0xFF4A90D9), width: 4)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          // Kotak bidik bergaya scanner modern (4 sudut siku)
          Center(
            child: SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                children: [
                  _sudutBidik(top: 0, left: 0),
                  _sudutBidik(top: 0, right: 0),
                  _sudutBidik(bottom: 0, left: 0),
                  _sudutBidik(bottom: 0, right: 0),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'Arahkan kamera ke QR Code',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}