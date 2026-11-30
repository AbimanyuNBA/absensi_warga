import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/warga.dart';
import '../services/warga_service.dart';
import 'form_warga_screen.dart';
import 'qr_code_screen.dart';
import 'scan_qr_screen.dart';
import 'absensi_warga_screen.dart';
import 'registrasi_warga_screen.dart' as reg;

class ListWargaScreen extends StatefulWidget {
  const ListWargaScreen({super.key});

  @override
  State<ListWargaScreen> createState() => _ListWargaScreenState();
}

class _ListWargaScreenState extends State<ListWargaScreen> {
  final _wargaService = WargaService();
  List<Warga> _wargaList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  Future<void> _muatData() async {
    setState(() => _isLoading = true);
    try {
      final data = await _wargaService.getAllWarga();
      if (!mounted) return;
      setState(() {
        _wargaList = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat data warga: $e')),
      );
    }
  }

  Future<void> _bukaForm({Warga? warga}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FormWargaScreen(warga: warga),
      ),
    );

    if (result == true) {
      await _muatData();
    }
  }

  Future<void> _konfirmasiHapus(Warga warga) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text('Yakin ingin menghapus data ${warga.nama}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin != true) return;

    try {
      await _wargaService.deleteWarga(
        id: warga.id!,
        imageUrl: warga.gambar,
      );
      if (!mounted) return;
      await _muatData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Data ${warga.nama} berhasil dihapus')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus data warga')),
      );
    }
  }

  Widget _buildAvatar(Warga warga) {
    if (warga.gambar == null || warga.gambar!.isEmpty) {
      return CircleAvatar(
        radius: 28,
        child: Text(
          warga.nama.isNotEmpty ? warga.nama[0].toUpperCase() : '?',
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: CachedNetworkImage(
        imageUrl: warga.gambar!,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        placeholder: (_, _) => const SizedBox(
          width: 56,
          height: 56,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorWidget: (_, _, _) => const CircleAvatar(
          radius: 28,
          child: Icon(Icons.broken_image),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Warga'),
        actions: [
          IconButton(
            icon: const Icon(Icons.face_retouching_natural),
            tooltip: 'Registrasi Wajah',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const reg.RegistrasiWajahScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.how_to_reg),
            tooltip: 'Absensi Wajah',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AbsensiWajahScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan QR',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ScanQrScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _muatData,
              child: _wargaList.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: MediaQuery.of(context).size.height * 0.7,
                        child: const Center(child: Text('Belum ada data warga')),
                      ),
                    )
                  : SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: _wargaList.map((item) {
                          final namaLokasi = item.lokasi?.namaLokasi ?? '-';

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: _buildAvatar(item),
                                title: Text(
                                  item.nama,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text('Alamat: ${item.alamat}'),
                                    Text('Telepon: ${item.noTelp}'),
                                    Text('Lokasi: $namaLokasi'),
                                  ],
                                ),
                                isThreeLine: true,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.qr_code,
                                        color: Colors.black87,
                                      ),
                                      tooltip: 'Lihat QR Code',
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                QrCodeScreen(warga: item),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      tooltip: 'Edit',
                                      onPressed: () => _bukaForm(warga: item),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      tooltip: 'Hapus',
                                      onPressed: () => _konfirmasiHapus(item),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _bukaForm(),
        tooltip: 'Tambah Warga',
        child: const Icon(Icons.add),
      ),
    );
  }
}