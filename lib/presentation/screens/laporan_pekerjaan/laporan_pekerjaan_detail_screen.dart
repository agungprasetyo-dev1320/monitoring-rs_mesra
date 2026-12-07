import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/laporan_pekerjaan_model.dart';
import '../../../data/services/laporan_pekerjaan_service.dart';

/// Normalise URL foto: ganti host lama (localhost / 127.0.0.1) dengan
/// host+path yang dipakai Flutter saat ini, agar device fisik bisa akses.
String _fixUrl(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  // Ambil base dari URL aktif → hapus trailing "/api"
  final base = ApiClient.instance.currentBaseUrl.replaceFirst(RegExp(r'/api$'), '');
  final serverOrigin = Uri.tryParse(base)?.origin ?? '';
  if (serverOrigin.isEmpty) return raw;
  // Ganti localhost / 127.0.0.1 (dengan atau tanpa port) ke origin server
  return raw
      .replaceFirst(RegExp(r'http://localhost(:\d+)?'), serverOrigin)
      .replaceFirst(RegExp(r'http://127\.0\.0\.1(:\d+)?'), serverOrigin);
}

class LaporanPekerjaanDetailScreen extends StatefulWidget {
  final int laporanId;

  const LaporanPekerjaanDetailScreen({super.key, required this.laporanId});

  @override
  State<LaporanPekerjaanDetailScreen> createState() =>
      _LaporanPekerjaanDetailScreenState();
}

class _LaporanPekerjaanDetailScreenState
    extends State<LaporanPekerjaanDetailScreen> {
  final _service = LaporanPekerjaanService();
  LaporanPekerjaanModel? _laporan;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await _service.getById(widget.laporanId);
      if (mounted) setState(() => _laporan = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Laporan'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _laporan == null
                  ? const Center(child: Text('Data tidak ditemukan.'))
                  : _buildBody(),
    );
  }

  Widget _buildBody() {
    final l = _laporan!;
    final waktu =
        DateFormat('dd MMM yyyy, HH:mm', 'id').format(l.waktuLapor.toLocal());

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Info ──
        _InfoCard(children: [
          _InfoRow(label: 'Area', value: l.penugasan?.area?.namaArea ?? '-'),
          _InfoRow(label: 'Petugas', value: l.petugas?.namaLengkap ?? '-'),
          _InfoRow(label: 'Waktu Lapor', value: waktu),
          _InfoRow(label: 'Status', value: l.statusLaporan, isStatus: true),
          if (l.catatanPekerjaan != null)
            _InfoRow(label: 'Catatan', value: l.catatanPekerjaan!),
        ]),

        const SizedBox(height: 16),

        // ── Foto ──
        if (l.foto.isNotEmpty) ...[
          Text(
            'Foto (${l.foto.length})',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemCount: l.foto.length,
            itemBuilder: (context, index) {
              final url = _fixUrl(l.foto[index].url);
              return GestureDetector(
                onTap: () => _openFullscreen(context, l.foto.map((f) => _fixUrl(f.url)).toList(), index),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: Colors.grey[200],
                      child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: Colors.grey[200],
                      child: const Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
        ],

        // ── Verifikasi ──
        if (l.verifikasi != null) ...[
          const Text('Verifikasi',
              style:
                  TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          _InfoCard(children: [
            _InfoRow(
              label: 'Status',
              value: l.verifikasi!.statusVerifikasi,
              isStatus: true,
            ),
            _InfoRow(
                label: 'Supervisor',
                value: l.verifikasi!.supervisor?.namaLengkap ?? '-'),
            _InfoRow(
              label: 'Waktu',
              value: DateFormat('dd MMM yyyy, HH:mm', 'id')
                  .format(l.verifikasi!.waktuVerifikasi.toLocal()),
            ),
            if (l.verifikasi!.catatanVerifikasi != null)
              _InfoRow(
                  label: 'Catatan',
                  value: l.verifikasi!.catatanVerifikasi!),
          ]),
        ],
      ],
    );
  }

  /// Buka viewer fullscreen dengan swipe antar foto.
  void _openFullscreen(
      BuildContext context, List<String> urls, int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FotoFullscreenViewer(
          urls: urls,
          initialIndex: initialIndex,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Fullscreen foto viewer — swipe kiri/kanan antar foto
// ─────────────────────────────────────────────────────────────

class _FotoFullscreenViewer extends StatefulWidget {
  final List<String> urls;
  final int initialIndex;

  const _FotoFullscreenViewer(
      {required this.urls, required this.initialIndex});

  @override
  State<_FotoFullscreenViewer> createState() => _FotoFullscreenViewerState();
}

class _FotoFullscreenViewerState extends State<_FotoFullscreenViewer> {
  late final PageController _pageCtrl;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialIndex;
    _pageCtrl = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${_current + 1} / ${widget.urls.length}',
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pageCtrl,
        itemCount: widget.urls.length,
        onPageChanged: (i) => setState(() => _current = i),
        itemBuilder: (context, index) {
          return InteractiveViewer(
            minScale: 0.8,
            maxScale: 5.0,
            child: Center(
              child: CachedNetworkImage(
                imageUrl: widget.urls[index],
                fit: BoxFit.contain,
                placeholder: (_, __) => const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
                errorWidget: (_, __, ___) => const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.broken_image, color: Colors.white54, size: 48),
                      SizedBox(height: 8),
                      Text('Gagal memuat foto',
                          style: TextStyle(color: Colors.white54)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      // Indikator titik bawah (hanya jika > 1 foto)
      bottomNavigationBar: widget.urls.length > 1
          ? Container(
              color: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.urls.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _current ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color:
                          i == _current ? Colors.white : Colors.white38,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Info card & row
// ─────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isStatus;

  const _InfoRow(
      {required this.label, required this.value, this.isStatus = false});

  Color _statusColor(String status) {
    return switch (status) {
      'menunggu' || 'baru' => Colors.orange,
      'disetujui' || 'selesai' => Colors.green,
      'minta_revisi' || 'diproses' => Colors.blue,
      'ditolak' => Colors.red,
      _ => Colors.grey,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style:
                    const TextStyle(color: Colors.black54, fontSize: 13)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: isStatus
                ? Chip(
                    label: Text(value,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12)),
                    backgroundColor: _statusColor(value),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.zero,
                  )
                : Text(value,
                    style:
                        const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
