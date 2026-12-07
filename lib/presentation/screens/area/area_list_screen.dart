import 'package:flutter/material.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/area_model.dart';
import '../../../data/services/area_service.dart';
import 'area_form_screen.dart';
import 'area_qr_screen.dart';

const _kBiru = Color(0xFF1565C0);

/// Layar manajemen area — supervisor only.
class AreaListScreen extends StatefulWidget {
  const AreaListScreen({super.key});

  @override
  State<AreaListScreen> createState() => _AreaListScreenState();
}

class _AreaListScreenState extends State<AreaListScreen> {
  final _service = AreaService();
  List<AreaModel> _list = [];
  bool _isLoading = true;
  String? _error;
  String _query = '';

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
      final result = await _service.getAll();
      // Urut abjad nama area
      result.sort((a, b) => a.namaArea.compareTo(b.namaArea));
      _list = result;
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleStatus(AreaModel area) async {
    try {
      await _service.toggleStatus(area.id);
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    }
  }

  List<AreaModel> get _filtered {
    if (_query.isEmpty) return _list;
    final q = _query.toLowerCase();
    return _list
        .where((a) =>
            a.namaArea.toLowerCase().contains(q) ||
            a.kodeArea.toLowerCase().contains(q) ||
            a.jenisArea.toLowerCase().contains(q) ||
            (a.lokasi?.toLowerCase().contains(q) ?? false))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Area'),
        backgroundColor: _kBiru,
        foregroundColor: Colors.white,
        actions: [
          // Tombol tambah di AppBar agar tidak menutupi konten
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Tambah Area',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AreaFormScreen()),
            ).then((_) => _load()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Text(_error!))
                : Column(
                    children: [
                      // ── Search bar ──
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                        child: TextField(
                          onChanged: (v) => setState(() => _query = v),
                          decoration: InputDecoration(
                            hintText: 'Cari nama, kode, jenis, lokasi…',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close, size: 18),
                                    onPressed: () =>
                                        setState(() => _query = ''),
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            isDense: true,
                          ),
                        ),
                      ),
                      // Jumlah hasil
                      if (_query.isNotEmpty)
                        Container(
                          color: Colors.grey.shade50,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          child: Row(
                            children: [
                              Text(
                                '${_filtered.length} area ditemukan',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      const Divider(height: 1),
                      // ── List ──
                      Expanded(
                        child: _list.isEmpty
                            ? const Center(child: Text('Belum ada area.'))
                            : _filtered.isEmpty
                                ? const Center(
                                    child: Text('Tidak ada area yang cocok.'))
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                        12, 8, 12, 24),
                                    itemCount: _filtered.length,
                                    itemBuilder: (context, index) {
                                      final area = _filtered[index];
                                      return _AreaTile(
                                        area: area,
                                        onToggle: () =>
                                            _toggleStatus(area),
                                        onQr: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (_) =>
                                                  AreaQrScreen(area: area)),
                                        ),
                                        onEdit: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (_) =>
                                                  AreaFormScreen(area: area)),
                                        ).then((_) => _load()),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Tile area — dua baris kompak
// ─────────────────────────────────────────────────────────────

class _AreaTile extends StatelessWidget {
  final AreaModel area;
  final VoidCallback onToggle;
  final VoidCallback onQr;
  final VoidCallback onEdit;

  const _AreaTile({
    required this.area,
    required this.onToggle,
    required this.onQr,
    required this.onEdit,
  });

  /// Ikon berdasarkan jenis area
  IconData get _ikon {
    final j = area.jenisArea.toLowerCase();
    if (j.contains('igd') || j.contains('icu') || j.contains('nicu')) {
      return Icons.emergency;
    }
    if (j.contains('rawat') || j.contains('ruang')) return Icons.bed_outlined;
    if (j.contains('toilet') || j.contains('wc')) return Icons.wc;
    if (j.contains('koridor') || j.contains('lobby')) {
      return Icons.meeting_room_outlined;
    }
    if (j.contains('sampah') || j.contains('limbah')) {
      return Icons.delete_outline;
    }
    if (j.contains('parkir') || j.contains('luar')) {
      return Icons.local_parking;
    }
    if (j.contains('operasi')) return Icons.local_hospital_outlined;
    return Icons.location_on_outlined;
  }

  /// Warna ikon berdasarkan status aktif saja
  Color get _ikonColor =>
      area.statusAktif ? _kBiru : Colors.grey;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      elevation: area.statusAktif ? 1 : 0.5,
      color: area.statusAktif ? Colors.white : Colors.grey.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: area.statusAktif
              ? _kBiru.withValues(alpha: 0.15)
              : Colors.grey.withValues(alpha: 0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            // Ikon jenis area
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _ikonColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(_ikon, size: 18, color: _ikonColor),
            ),
            const SizedBox(width: 10),

            // Info dua baris
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Baris 1: nama + badge status
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          area.namaArea,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: area.statusAktif
                                ? Colors.black87
                                : Colors.black38,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (!area.statusAktif)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Nonaktif',
                            style: TextStyle(
                                fontSize: 9,
                                color: Colors.grey,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  // Baris 2: kode · jenis · lokasi
                  Text(
                    [
                      area.kodeArea,
                      _kapitalisasi(area.jenisArea),
                      if (area.lokasi != null && area.lokasi!.isNotEmpty)
                        area.lokasi!,
                    ].join(' · '),
                    style: const TextStyle(
                        fontSize: 11, color: Colors.black45),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            const SizedBox(width: 4),

            // Menu titik tiga dengan label aksi jelas
            SizedBox(
              width: 32,
              height: 32,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                iconSize: 18,
                icon: const Icon(Icons.more_vert, color: Colors.black45),
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      onEdit();
                    case 'toggle':
                      onToggle();
                    case 'qr':
                      onQr();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(children: [
                      Icon(Icons.edit_outlined, size: 16, color: _kBiru),
                      SizedBox(width: 10),
                      Text('Edit Area'),
                    ]),
                  ),
                  const PopupMenuItem(
                    value: 'qr',
                    child: Row(children: [
                      Icon(Icons.qr_code, size: 16, color: _kBiru),
                      SizedBox(width: 10),
                      Text('Lihat QR Code'),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Row(children: [
                      Icon(
                        area.statusAktif
                            ? Icons.block
                            : Icons.check_circle_outline,
                        size: 16,
                        color: area.statusAktif
                            ? Colors.orange
                            : Colors.green,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        area.statusAktif ? 'Nonaktifkan' : 'Aktifkan',
                      ),
                    ]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _kapitalisasi(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
