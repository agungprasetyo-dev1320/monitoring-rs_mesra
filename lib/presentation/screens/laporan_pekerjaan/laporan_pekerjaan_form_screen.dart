import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/penugasan_model.dart';
import '../../../data/services/laporan_pekerjaan_service.dart';

/// Form buat laporan pekerjaan — petugas.
/// Bisa dibuka dari QR scanner (penugasanAktif dari data scan)
/// atau dari daftar penugasan (penugasan langsung).
class LaporanPekerjaanFormScreen extends StatefulWidget {
  final PenugasanModel penugasan;

  const LaporanPekerjaanFormScreen({super.key, required this.penugasan});

  @override
  State<LaporanPekerjaanFormScreen> createState() =>
      _LaporanPekerjaanFormScreenState();
}

class _LaporanPekerjaanFormScreenState
    extends State<LaporanPekerjaanFormScreen> {
  final _service = LaporanPekerjaanService();
  final _picker = ImagePicker();
  final _catatanController = TextEditingController();
  final List<File> _fotoFiles = [];
  bool _isSubmitting = false;

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto(ImageSource source) async {
    if (_fotoFiles.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimal 5 foto per laporan.')),
      );
      return;
    }

    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1920,
    );
    if (picked == null) return;

    setState(() => _fotoFiles.add(File(picked.path)));
  }

  void _hapusFoto(int index) {
    setState(() => _fotoFiles.removeAt(index));
  }

  Future<void> _submit() async {
    if (_fotoFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tambahkan minimal 1 foto sebagai bukti pekerjaan.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await _service.submit(
        idPenugasan: widget.penugasan.id,
        catatanPekerjaan: _catatanController.text.trim().isEmpty
            ? null
            : _catatanController.text.trim(),
        fotoFiles: _fotoFiles,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan berhasil dikirim dan menunggu verifikasi.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showPilihSumber() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Ambil Foto dari Kamera'),
              onTap: () {
                Navigator.pop(context);
                _ambilFoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(context);
                _ambilFoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final penugasan = widget.penugasan;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Laporan'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Info area & penugasan
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    penugasan.area?.namaArea ?? 'Area #${penugasan.idArea}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  if (penugasan.area?.lokasi != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on,
                            size: 14, color: Colors.black54),
                        const SizedBox(width: 4),
                        Text(
                          penugasan.area!.lokasi!,
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black54),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    '${penugasan.jamMulaiRencana} – ${penugasan.jamSelesaiRencana}',
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                  if (penugasan.instruksi != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Instruksi: ${penugasan.instruksi}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Foto
          Row(
            children: [
              const Text(
                'Foto Bukti Pekerjaan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(width: 6),
              Text(
                '(${_fotoFiles.length}/5)',
                style: const TextStyle(color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_fotoFiles.isNotEmpty) ...[
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _fotoFiles.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) => Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        _fotoFiles[index],
                        width: 110,
                        height: 110,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => _hapusFoto(index),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(4),
                          child: const Icon(Icons.close,
                              color: Colors.white, size: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: _fotoFiles.length >= 5 ? null : _showPilihSumber,
            icon: const Icon(Icons.add_a_photo),
            label: const Text('Tambah Foto'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          const SizedBox(height: 16),

          // Catatan
          TextField(
            controller: _catatanController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              hintText: 'Tuliskan catatan pekerjaan jika ada...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),

          // Tombol kirim
          FilledButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.send),
            label: Text(_isSubmitting ? 'Mengirim...' : 'Kirim Laporan'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1565C0),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ),
    );
  }
}
