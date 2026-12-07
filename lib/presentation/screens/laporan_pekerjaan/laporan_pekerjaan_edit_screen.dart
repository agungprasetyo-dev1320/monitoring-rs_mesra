import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_exception.dart';
import '../../../data/models/foto_laporan_model.dart';
import '../../../data/models/laporan_pekerjaan_model.dart';
import '../../../data/services/laporan_pekerjaan_service.dart';

/// Edit laporan yang masih berstatus 'menunggu'.
/// - Ubah catatan
/// - Hapus foto lama
/// - Tambah foto baru
class LaporanPekerjaanEditScreen extends StatefulWidget {
  final LaporanPekerjaanModel laporan;

  const LaporanPekerjaanEditScreen({super.key, required this.laporan});

  @override
  State<LaporanPekerjaanEditScreen> createState() =>
      _LaporanPekerjaanEditScreenState();
}

class _LaporanPekerjaanEditScreenState
    extends State<LaporanPekerjaanEditScreen> {
  final _svc = LaporanPekerjaanService();
  final _catatanCtrl = TextEditingController();
  final _picker = ImagePicker();

  late List<FotoLaporanModel> _fotoLama;
  final Set<int> _hapusFotoIds = {};   // id foto lama yang akan dihapus
  final List<File> _fotoBaru = [];     // file foto baru yang akan diupload

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _catatanCtrl.text = widget.laporan.catatanPekerjaan ?? '';
    _fotoLama = List.from(widget.laporan.foto);
  }

  @override
  void dispose() {
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _tambahFoto() async {
    final picked = await _picker.pickMultiImage(imageQuality: 80);
    if (picked.isEmpty) return;
    setState(() {
      for (final x in picked) {
        _fotoBaru.add(File(x.path));
      }
    });
  }

  Future<void> _tambahFotoKamera() async {
    final picked = await _picker.pickImage(
        source: ImageSource.camera, imageQuality: 80);
    if (picked == null) return;
    setState(() => _fotoBaru.add(File(picked.path)));
  }

  int get _totalFotoAktif =>
      _fotoLama.where((f) => !_hapusFotoIds.contains(f.id)).length +
      _fotoBaru.length;

  Future<void> _simpan() async {
    if (_totalFotoAktif == 0) {
      _snack('Laporan harus memiliki minimal 1 foto.', isError: true);
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _svc.update(
        id: widget.laporan.id,
        catatanPekerjaan: _catatanCtrl.text.trim().isEmpty
            ? null
            : _catatanCtrl.text.trim(),
        fotoBaru: _fotoBaru.isEmpty ? null : _fotoBaru,
        hapusFotoIds: _hapusFotoIds.isEmpty ? null : _hapusFotoIds.toList(),
      );
      if (!mounted) return;
      _snack('Laporan berhasil diperbarui.', isError: false);
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      _snack(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _snack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Laporan'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          TextButton.icon(
            onPressed: _isSaving ? null : _simpan,
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save, color: Colors.white, size: 18),
            label: Text(
              _isSaving ? 'Menyimpan...' : 'Simpan',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Info area ──
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1565C0).withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on,
                    size: 18, color: Color(0xFF1565C0)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.laporan.penugasan?.area?.namaArea ??
                        'Laporan #${widget.laporan.id}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Catatan ──
          TextFormField(
            controller: _catatanCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan Pekerjaan (opsional)',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),

          const SizedBox(height: 20),

          // ── Foto yang ada ──
          Row(
            children: [
              const Text('Foto Laporan',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14)),
              const Spacer(),
              Text(
                '$_totalFotoAktif foto aktif',
                style: TextStyle(
                    fontSize: 12,
                    color: _totalFotoAktif == 0
                        ? Colors.red
                        : Colors.black54),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Grid foto lama
          if (_fotoLama.isNotEmpty)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
              ),
              itemCount: _fotoLama.length,
              itemBuilder: (_, i) {
                final foto = _fotoLama[i];
                final dihapus = _hapusFotoIds.contains(foto.id);

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Opacity(
                        opacity: dihapus ? 0.3 : 1.0,
                        child: foto.url != null
                            ? Image.network(foto.url!, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    Container(color: Colors.grey[200],
                                        child: const Icon(Icons.broken_image)))
                            : Container(color: Colors.grey[200]),
                      ),
                    ),
                    // Tombol hapus/batal
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => setState(() {
                          if (dihapus) {
                            _hapusFotoIds.remove(foto.id);
                          } else {
                            _hapusFotoIds.add(foto.id);
                          }
                        }),
                        child: Container(
                          decoration: BoxDecoration(
                            color: dihapus
                                ? Colors.green
                                : Colors.red,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            dihapus ? Icons.undo : Icons.close,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ),
                    if (dihapus)
                      const Center(
                        child: Text('DIHAPUS',
                            style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                                fontSize: 11)),
                      ),
                  ],
                );
              },
            ),

          const SizedBox(height: 10),

          // Grid foto baru
          if (_fotoBaru.isNotEmpty)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
              ),
              itemCount: _fotoBaru.length,
              itemBuilder: (_, i) => Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(_fotoBaru[i], fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _fotoBaru.removeAt(i)),
                      child: Container(
                        decoration: const BoxDecoration(
                            color: Colors.red, shape: BoxShape.circle),
                        padding: const EdgeInsets.all(4),
                        child: const Icon(Icons.close,
                            color: Colors.white, size: 14),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text('BARU',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 12),

          // Tombol tambah foto
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _tambahFoto,
                  icon: const Icon(Icons.photo_library, size: 18),
                  label: const Text('Galeri'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1565C0),
                    side: const BorderSide(color: Color(0xFF1565C0)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _tambahFotoKamera,
                  icon: const Icon(Icons.camera_alt, size: 18),
                  label: const Text('Kamera'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1565C0),
                    side: const BorderSide(color: Color(0xFF1565C0)),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Tombol simpan bawah
          FilledButton.icon(
            onPressed: _isSaving ? null : _simpan,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save),
            label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Perubahan'),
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
