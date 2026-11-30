import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/lokasi.dart';
import '../models/warga.dart';
import '../services/warga_service.dart';

class FormWargaScreen extends StatefulWidget {
  final Warga? warga;

  const FormWargaScreen({super.key, this.warga});

  @override
  State<FormWargaScreen> createState() => _FormWargaScreenState();
}

class _FormWargaScreenState extends State<FormWargaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _wargaService = WargaService();
  final _picker = ImagePicker();

  late final TextEditingController _namaController;
  late final TextEditingController _alamatController;
  late final TextEditingController _teleponController;

  List<Lokasi> _lokasiList = [];
  int? _selectedLokasiId;

  Uint8List? _imageBytes;
  String? _originalFileName;
  String? _oldImageUrl;

  bool _isLoadingLokasi = true;
  String? _lokasiError;
  bool _isSaving = false;

  bool get _isEdit => widget.warga != null;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.warga?.nama ?? '');
    _alamatController = TextEditingController(text: widget.warga?.alamat ?? '');
    _teleponController =
        TextEditingController(text: widget.warga?.noTelp ?? '');
    _selectedLokasiId = widget.warga?.lokasiId;
    _oldImageUrl = widget.warga?.gambar;

    _loadLokasi();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _alamatController.dispose();
    _teleponController.dispose();
    super.dispose();
  }

  Future<void> _loadLokasi() async {
    setState(() {
      _isLoadingLokasi = true;
      _lokasiError = null;
    });
    try {
      final data = await _wargaService.getAllLokasi();
      if (!mounted) return;
      setState(() {
        _lokasiList = data;
        if (!data.any((l) => l.id == _selectedLokasiId)) {
          _selectedLokasiId = null;
        }
        if (data.isEmpty) {
          _lokasiError =
              'Data lokasi kosong. Jalankan SQL (tabel lokasi + policy select) di Supabase.';
        }
        _isLoadingLokasi = false;
      });
    } catch (e) {
      debugPrint('Error load lokasi: $e');
      if (!mounted) return;
      setState(() {
        _lokasiError = 'Gagal memuat lokasi: $e';
        _isLoadingLokasi = false;
      });
    }
  }

  Future<void> _pilihGambar() async {
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    setState(() {
      _imageBytes = bytes;
      _originalFileName = picked.name;
    });
  }

  Future<void> _simpanData() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedLokasiId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lokasi wajib dipilih')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      if (_isEdit) {
        await _wargaService.updateWarga(
          id: widget.warga!.id!,
          nama: _namaController.text.trim(),
          alamat: _alamatController.text.trim(),
          nomorTelepon: _teleponController.text.trim(),
          lokasiId: _selectedLokasiId!,
          imageBytes: _imageBytes,
          originalFileName: _originalFileName,
          oldImageUrl: _oldImageUrl,
        );
      } else {
        await _wargaService.tambahWarga(
          nama: _namaController.text.trim(),
          alamat: _alamatController.text.trim(),
          nomorTelepon: _teleponController.text.trim(),
          lokasiId: _selectedLokasiId!,
          imageBytes: _imageBytes,
          originalFileName: _originalFileName,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Error simpan warga: $e');
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan data warga: $e')),
      );
    }
  }

  Widget _buildPreviewGambar() {
    if (_imageBytes != null) {
      return Image.memory(
        _imageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (_oldImageUrl != null && _oldImageUrl!.isNotEmpty) {
      return Image.network(
        _oldImageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => const Center(
          child: Text('Ketuk untuk pilih gambar'),
        ),
      );
    }

    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_outlined, size: 40),
        SizedBox(height: 8),
        Text('Ketuk untuk pilih gambar'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Warga' : 'Tambah Warga'),
      ),
      body: _isLoadingLokasi
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GestureDetector(
                      onTap: _isSaving ? null : _pilihGambar,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 180,
                          color: Colors.grey.shade200,
                          child: _buildPreviewGambar(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _namaController,
                      decoration: const InputDecoration(
                        labelText: 'Nama',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _alamatController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Alamat',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Alamat wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _teleponController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Nomor Telepon',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nomor telepon wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    if (_lokasiError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _lokasiError!,
                              style: TextStyle(color: Colors.red.shade900),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: _loadLokasi,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Coba lagi'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    DropdownButtonFormField<int>(
                      initialValue: _selectedLokasiId,
                      decoration: const InputDecoration(
                        labelText: 'Lokasi',
                        border: OutlineInputBorder(),
                      ),
                      items: _lokasiList
                          .map(
                            (lokasi) => DropdownMenuItem<int>(
                              value: lokasi.id,
                              child: Text(lokasi.namaLokasi),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() => _selectedLokasiId = value);
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Lokasi wajib dipilih';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _simpanData,
                        child: _isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(_isEdit ? 'Simpan Perubahan' : 'Simpan'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}