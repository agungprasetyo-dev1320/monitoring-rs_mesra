import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';
import '../../../data/models/area_model.dart';

/// Menampilkan QR code untuk satu area — supervisor.
class AreaQrScreen extends StatefulWidget {
  final AreaModel area;

  const AreaQrScreen({super.key, required this.area});

  @override
  State<AreaQrScreen> createState() => _AreaQrScreenState();
}

class _AreaQrScreenState extends State<AreaQrScreen> {
  final _screenshotController = ScreenshotController();
  bool _isSaving = false;

  Future<void> _simpanKeGaleri() async {
    setState(() => _isSaving = true);

    try {
      // Minta izin akses galeri
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess) {
        await Gal.requestAccess();
      }

      // Capture widget QR menjadi bytes gambar
      final imageBytes = await _screenshotController.captureFromLongWidget(
        _buildKartuQr(),
        pixelRatio: 3.0,
      );

      // Simpan ke galeri
      await Gal.putImageBytes(imageBytes, name: 'QR_${widget.area.kodeArea}');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('QR ${widget.area.namaArea} berhasil disimpan ke galeri'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Widget kartu QR yang akan di-capture menjadi gambar
  Widget _buildKartuQr() {
    return Material(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.area.namaArea,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              widget.area.kodeArea,
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
            if (widget.area.lokasi != null) ...[
              const SizedBox(height: 4),
              Text(
                widget.area.lokasi!,
                style: const TextStyle(fontSize: 12, color: Colors.black45),
              ),
            ],
            const SizedBox(height: 24),
            QrImageView(
              data: widget.area.qrCodeData,
              version: QrVersions.auto,
              size: 260,
            ),
            const SizedBox(height: 12),
            Text(
              widget.area.qrCodeData,
              style: const TextStyle(fontSize: 10, color: Colors.black38),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Scan untuk verifikasi area kebersihan\nRS Mesra',
              style: TextStyle(fontSize: 11, color: Colors.black45),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Code Area'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.download),
            tooltip: 'Simpan ke Galeri',
            onPressed: _isSaving ? null : _simpanKeGaleri,
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.area.namaArea,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                widget.area.kodeArea,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 32),
              // Widget yang akan di-capture
              Screenshot(
                controller: _screenshotController,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: QrImageView(
                    data: widget.area.qrCodeData,
                    version: QrVersions.auto,
                    size: 240,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                widget.area.qrCodeData,
                style: const TextStyle(fontSize: 11, color: Colors.black38),
                textAlign: TextAlign.center,
              ),
              if (widget.area.lokasi != null) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.location_on, size: 16, color: Colors.black54),
                    const SizedBox(width: 4),
                    Text(widget.area.lokasi!,
                        style: const TextStyle(color: Colors.black54)),
                  ],
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _simpanKeGaleri,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.save_alt),
                  label: Text(_isSaving ? 'Menyimpan...' : 'Simpan ke Galeri'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
