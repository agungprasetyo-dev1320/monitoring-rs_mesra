import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/area_model.dart';
import '../../../data/models/penugasan_model.dart';
import '../../../data/services/area_service.dart';
import '../../../data/services/laporan_pekerjaan_service.dart';

/// Scan QR code area — petugas.
/// Setelah scan: tampil info area + pilihan ambil/pilih foto langsung.
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final _areaService = AreaService();
  final _laporanService = LaporanPekerjaanService();
  final _controller = MobileScannerController();
  final _picker = ImagePicker();
  bool _isProcessing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    setState(() => _isProcessing = true);
    _controller.stop();

    try {
      final data = await _areaService.scanQr(barcode!.rawValue!);
      if (!mounted) return;
      _showAreaDialog(data);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
      setState(() => _isProcessing = false);
      _controller.start();
    }
  }

  void _showAreaDialog(Map<String, dynamic> data) {
    final responseData = data['data'] as Map<String, dynamic>?;
    if (responseData == null) return;

    final areaJson = responseData['area'] as Map<String, dynamic>?;
    if (areaJson == null) return;

    final area = AreaModel.fromJson(areaJson);
    final penugasanList = responseData['penugasan_aktif'] as List<dynamic>? ?? [];
    final penugasanAktif = penugasanList
        .map((e) => PenugasanModel.fromJson(e as Map<String, dynamic>))
        .toList();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _AreaDialog(
        area: area,
        penugasanAktif: penugasanAktif,
        onAmbilFoto: (source) async {
          Navigator.pop(ctx);
          await _ambilFotoLaporan(area, penugasanAktif, source);
        },
        onTutup: () {
          Navigator.pop(ctx);
          setState(() => _isProcessing = false);
          _controller.start();
        },
      ),
    );
  }

  Future<void> _ambilFotoLaporan(
    AreaModel area,
    List<PenugasanModel> penugasanAktif,
    ImageSource source,
  ) async {
    // Ambil beberapa foto sekaligus
    final List<File> fotoFiles = [];

    if (source == ImageSource.gallery) {
      // Galeri: bisa pilih banyak
      final picked = await _picker.pickMultiImage(imageQuality: 80);
      for (final f in picked) {
        fotoFiles.add(File(f.path));
      }
    } else {
      // Kamera: satu per satu, bisa tambah lagi
      while (true) {
        final picked = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        );
        if (picked == null) break;
        fotoFiles.add(File(picked.path));

        if (!mounted) break;
        final tambahLagi = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Foto ditambahkan'),
            content: Text(
                '${fotoFiles.length} foto. Ambil foto lagi?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Selesai'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Foto Lagi'),
              ),
            ],
          ),
        );
        if (tambahLagi != true) break;
      }
    }

    if (fotoFiles.isEmpty || !mounted) {
      setState(() => _isProcessing = false);
      _controller.start();
      return;
    }

    // Tampil form konfirmasi sebelum kirim
    if (!mounted) return;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _KonfirmasiLaporanScreen(
          area: area,
          penugasanAktif: penugasanAktif,
          fotoFiles: fotoFiles,
          laporanService: _laporanService,
        ),
      ),
    );

    if (mounted) {
      setState(() => _isProcessing = false);
      if (result == true) {
        Navigator.pop(context, true); // kembali ke home dan refresh
      } else {
        _controller.start();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Area'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: _controller,
              builder: (_, state, __) => Icon(
                state.torchState == TorchState.on
                    ? Icons.flash_on
                    : Icons.flash_off,
              ),
            ),
            onPressed: _controller.toggleTorch,
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Text(
              _isProcessing ? 'Memproses...' : 'Arahkan ke QR code area',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Dialog info area + pilihan foto
// ─────────────────────────────────────────────────────────────

class _AreaDialog extends StatelessWidget {
  final AreaModel area;
  final List<PenugasanModel> penugasanAktif;
  final void Function(ImageSource) onAmbilFoto;
  final VoidCallback onTutup;

  const _AreaDialog({
    required this.area,
    required this.penugasanAktif,
    required this.onAmbilFoto,
    required this.onTutup,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.location_on, color: Color(0xFF1565C0)),
          const SizedBox(width: 8),
          const Text('Area Ditemukan'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            area.namaArea,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 17),
          ),
          const SizedBox(height: 4),
          Text('Kode: ${area.kodeArea}',
              style: const TextStyle(color: Colors.black54, fontSize: 13)),
          Text('Jenis: ${area.jenisArea}',
              style: const TextStyle(color: Colors.black54, fontSize: 13)),
          if (area.lokasi != null)
            Text('Lokasi: ${area.lokasi}',
                style:
                    const TextStyle(color: Colors.black54, fontSize: 13)),
          if (penugasanAktif.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(),
            const Text('Penugasan aktif:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ...penugasanAktif.map((p) => Text(
                  '• ${p.jamMulaiRencana}–${p.jamSelesaiRencana}',
                  style: const TextStyle(fontSize: 12),
                )),
          ],
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            'Ambil foto sebagai bukti kebersihan:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          // Tombol Kamera
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => onAmbilFoto(ImageSource.camera),
              icon: const Icon(Icons.camera_alt),
              label: const Text('Ambil Foto dari Kamera'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Tombol Galeri
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => onAmbilFoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library),
              label: const Text('Pilih dari Galeri'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF1565C0),
                side: const BorderSide(color: Color(0xFF1565C0)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onTutup,
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Screen konfirmasi & kirim laporan
// ─────────────────────────────────────────────────────────────

class _KonfirmasiLaporanScreen extends StatefulWidget {
  final AreaModel area;
  final List<PenugasanModel> penugasanAktif;
  final List<File> fotoFiles;
  final LaporanPekerjaanService laporanService;

  const _KonfirmasiLaporanScreen({
    required this.area,
    required this.penugasanAktif,
    required this.fotoFiles,
    required this.laporanService,
  });

  @override
  State<_KonfirmasiLaporanScreen> createState() =>
      _KonfirmasiLaporanScreenState();
}

class _KonfirmasiLaporanScreenState
    extends State<_KonfirmasiLaporanScreen> {
  final _catatanController = TextEditingController();
  final _picker = ImagePicker();
  late List<File> _fotoFiles;
  bool _isSubmitting = false;
  PenugasanModel? _selectedPenugasan;

  @override
  void initState() {
    super.initState();
    _fotoFiles = List.from(widget.fotoFiles);
    if (widget.penugasanAktif.isNotEmpty) {
      _selectedPenugasan = widget.penugasanAktif.first;
    }
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _tambahFoto(ImageSource source) async {
    if (_fotoFiles.length >= 5) return;
    final picked = await _picker.pickImage(
        source: source, imageQuality: 80);
    if (picked != null) {
      setState(() => _fotoFiles.add(File(picked.path)));
    }
  }

  Future<void> _kirim() async {
    if (_selectedPenugasan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada penugasan aktif untuk area ini.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await widget.laporanService.submit(
        idPenugasan: _selectedPenugasan!.id,
        catatanPekerjaan: _catatanController.text.trim().isEmpty
            ? null
            : _catatanController.text.trim(),
        fotoFiles: _fotoFiles,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan berhasil dikirim! ✅'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konfirmasi Laporan'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Info area
          Card(
            color: const Color(0xFF1565C0).withValues(alpha: 0.08),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.location_on,
                      color: Color(0xFF1565C0), size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.area.namaArea,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16)),
                        if (widget.area.lokasi != null)
                          Text(widget.area.lokasi!,
                              style: const TextStyle(
                                  color: Colors.black54, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Jika tidak ada penugasan aktif — tampil peringatan
          if (widget.penugasanAktif.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber, color: Colors.orange),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tidak ada penugasan aktif di area ini. '
                      'Laporan tidak bisa dikirim tanpa penugasan.',
                      style: TextStyle(color: Colors.orange, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

          if (widget.penugasanAktif.length > 1) ...[
            const Text('Pilih Penugasan:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            ...widget.penugasanAktif.map((p) => RadioListTile<PenugasanModel>(
                  value: p,
                  groupValue: _selectedPenugasan,
                  onChanged: (v) => setState(() => _selectedPenugasan = v),
                  title: Text(
                      '${p.jamMulaiRencana}–${p.jamSelesaiRencana}'),
                  contentPadding: EdgeInsets.zero,
                )),
            const SizedBox(height: 8),
          ],

          // Preview foto
          Row(
            children: [
              Text('Foto Bukti (${_fotoFiles.length}/5)',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              const Spacer(),
              if (_fotoFiles.length < 5)
                TextButton.icon(
                  onPressed: () => _tambahFoto(ImageSource.camera),
                  icon: const Icon(Icons.add_a_photo, size: 16),
                  label: const Text('Tambah'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 110,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _fotoFiles.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(_fotoFiles[i],
                        width: 110,
                        height: 110,
                        fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _fotoFiles.removeAt(i)),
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
          const SizedBox(height: 16),

          // Catatan
          TextField(
            controller: _catatanController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              hintText: 'Tuliskan catatan jika ada...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),

          // Tombol kirim
          FilledButton.icon(
            onPressed: (_isSubmitting ||
                    widget.penugasanAktif.isEmpty ||
                    _fotoFiles.isEmpty)
                ? null
                : _kirim,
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
