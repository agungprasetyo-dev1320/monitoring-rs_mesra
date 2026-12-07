import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/laporan_area_kotor_model.dart';
import '../../../data/services/laporan_area_kotor_service.dart';
import '../../../providers/auth_provider.dart';
import 'laporan_area_kotor_detail_screen.dart';
import 'laporkan_area_kotor_screen.dart';

class LaporanAreaKotorListScreen extends StatefulWidget {
  const LaporanAreaKotorListScreen({super.key});

  @override
  State<LaporanAreaKotorListScreen> createState() =>
      _LaporanAreaKotorListScreenState();
}

class _LaporanAreaKotorListScreenState
    extends State<LaporanAreaKotorListScreen> {
  final _service = LaporanAreaKotorService();
  List<LaporanAreaKotorModel> _list = [];
  bool _isLoading = true;
  String? _error;
  String? _filterStatus;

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
      final auth = context.read<AuthProvider>();
      if (auth.isSupervisor) {
        _list = await _service.getAll();
      } else {
        _list = await _service.getSaya();
      }
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<LaporanAreaKotorModel> get _filtered {
    if (_filterStatus == null) return _list;
    return _list.where((l) => l.statusTindakLanjut == _filterStatus).toList();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Area Kotor'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      // Baik supervisor maupun petugas bisa laporkan
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const LaporkanAreaKotorScreen()),
        ).then((_) => _load()),
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Laporkan'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Text(_error!))
                : Column(
                    children: [
                      // ── Filter bar ──
                      _FilterBar(
                        selected: _filterStatus,
                        onChanged: (s) =>
                            setState(() => _filterStatus = s),
                        counts: {
                          null: _list.length,
                          'baru': _list
                              .where((l) =>
                                  l.statusTindakLanjut == 'baru')
                              .length,
                          'diproses': _list
                              .where((l) =>
                                  l.statusTindakLanjut == 'diproses')
                              .length,
                          'selesai': _list
                              .where((l) =>
                                  l.statusTindakLanjut == 'selesai')
                              .length,
                        },
                      ),
                      Expanded(
                        child: _filtered.isEmpty
                            ? const Center(
                                child: Text('Tidak ada laporan.'))
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                    12, 8, 12, 100),
                                itemCount: _filtered.length,
                                itemBuilder: (context, index) {
                                  final laporan = _filtered[index];
                                  return _AreaKotorTile(
                                    laporan: laporan,
                                    isSupervisor: auth.isSupervisor,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            LaporanAreaKotorDetailScreen(
                                                laporanId: laporan.id),
                                      ),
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

// ─── Filter bar ──────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onChanged;
  final Map<String?, int> counts;

  const _FilterBar({
    required this.selected,
    required this.onChanged,
    required this.counts,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _chip(null, 'Semua', Colors.grey),
            const SizedBox(width: 8),
            _chip('baru', 'Baru', Colors.red),
            const SizedBox(width: 8),
            _chip('diproses', 'Diproses', Colors.orange),
            const SizedBox(width: 8),
            _chip('selesai', 'Selesai', Colors.green),
          ],
        ),
      ),
    );
  }

  Widget _chip(String? value, String label, Color color) {
    final isSelected = selected == value;
    final count = counts[value] ?? 0;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isSelected
                  ? color
                  : color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : color,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.3)
                    : color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Tile compact ─────────────────────────────────────────────

class _AreaKotorTile extends StatelessWidget {
  final LaporanAreaKotorModel laporan;
  final bool isSupervisor;
  final VoidCallback onTap;

  const _AreaKotorTile({
    required this.laporan,
    required this.isSupervisor,
    required this.onTap,
  });

  Color get _prioritasColor => switch (laporan.prioritas) {
        'tinggi' => Colors.red,
        'normal' => Colors.orange,
        'rendah' => Colors.green,
        _ => Colors.grey,
      };

  Color get _statusColor => switch (laporan.statusTindakLanjut) {
        'baru' => Colors.red,
        'diproses' => Colors.orange,
        'selesai' => Colors.green,
        _ => Colors.grey,
      };

  String get _statusLabel => switch (laporan.statusTindakLanjut) {
        'baru' => 'Baru',
        'diproses' => 'Diproses',
        'selesai' => 'Selesai',
        _ => laporan.statusTindakLanjut,
      };

  @override
  Widget build(BuildContext context) {
    final waktu = DateFormat('dd MMM, HH:mm', 'id')
        .format(laporan.waktuLapor.toLocal());

    // Badge khusus: laporan dari supervisor yang belum ada petugas
    final perluAssign = isSupervisor &&
        laporan.dariSupervisor &&
        laporan.idPetugasDitugaskan == null &&
        laporan.statusTindakLanjut == 'baru';

    // Badge untuk petugas: ini tugas dari supervisor
    final tugasDariSupervisor =
        !isSupervisor && laporan.dariSupervisor;

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: _prioritasColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              // ── Ikon prioritas ──
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _prioritasColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.warning_amber,
                    size: 18, color: _prioritasColor),
              ),
              const SizedBox(width: 10),

              // ── Info ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            laporan.area?.namaArea ??
                                'Area #${laporan.idArea}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (tugasDariSupervisor) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1565C0)
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Dari Supervisor',
                              style: TextStyle(
                                  fontSize: 9,
                                  color: Color(0xFF1565C0),
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      laporan.deskripsiKondisi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.black54),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.access_time,
                            size: 10, color: Colors.black38),
                        const SizedBox(width: 3),
                        Text(waktu,
                            style: const TextStyle(
                                fontSize: 10, color: Colors.black45)),
                        if (isSupervisor &&
                            laporan.petugasDitugaskan != null) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.person,
                              size: 10, color: Colors.black38),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              laporan.petugasDitugaskan!.namaLengkap,
                              style: const TextStyle(
                                  fontSize: 10, color: Colors.black45),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // ── Badge kanan ──
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _statusLabel,
                      style: TextStyle(
                        fontSize: 10,
                        color: _statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (perluAssign) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Belum ada petugas',
                        style: TextStyle(
                            fontSize: 9,
                            color: Colors.red,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  if (laporan.sudahAdaFotoBersih) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Foto bersih ✓',
                        style: TextStyle(
                            fontSize: 9,
                            color: Colors.green,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
