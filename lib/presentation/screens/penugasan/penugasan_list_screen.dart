import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/penugasan_model.dart';
import '../../../data/services/penugasan_service.dart';
import '../../../providers/auth_provider.dart';
import '../laporan_pekerjaan/laporan_pekerjaan_form_screen.dart';
import 'penugasan_form_screen.dart';
import 'penugasan_otomatis_screen.dart';

/// Layar daftar penugasan — supervisor melihat semua, petugas melihat miliknya.
class PenugasanListScreen extends StatefulWidget {
  const PenugasanListScreen({super.key});

  @override
  State<PenugasanListScreen> createState() => _PenugasanListScreenState();
}

class _PenugasanListScreenState extends State<PenugasanListScreen> {
  final _service = PenugasanService();
  List<PenugasanModel> _list = [];
  bool _isLoading = true;
  String? _error;

  String? _filterStatus; // null = semua
  DateTime _tanggalFilter = DateTime.now();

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
      final tanggalStr = DateFormat('yyyy-MM-dd').format(_tanggalFilter);
      if (auth.isSupervisor) {
        _list = await _service.getAll(tanggal: tanggalStr);
      } else {
        _list = await _service.getSaya();
        _list = _list
            .where((p) =>
                p.tanggalTugas.year == _tanggalFilter.year &&
                p.tanggalTugas.month == _tanggalFilter.month &&
                p.tanggalTugas.day == _tanggalFilter.day)
            .toList();
      }
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalFilter,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _tanggalFilter = picked);
      _load();
    }
  }

  List<PenugasanModel> get _filteredList {
    if (_filterStatus == null) return _list;
    return _list.where((p) => p.statusPenugasan == _filterStatus).toList();
  }

  int get _totalBelum =>
      _list.where((p) => p.statusPenugasan == 'dijadwalkan').length;
  int get _totalProses =>
      _list.where((p) => p.statusPenugasan == 'dikerjakan').length;
  int get _totalSelesai =>
      _list.where((p) => p.statusPenugasan == 'selesai').length;

  Map<String, List<PenugasanModel>> _groupBySesi(List<PenugasanModel> items) {
    final groups = <String, List<PenugasanModel>>{};
    for (final p in items) {
      final sesi = _getSesiLabel(p.jamMulaiRencana);
      groups.putIfAbsent(sesi, () => []).add(p);
    }
    return Map.fromEntries(
      groups.entries.toList()
        ..sort((a, b) {
          final jamA = items
              .firstWhere(
                  (p) => _getSesiLabel(p.jamMulaiRencana) == a.key)
              .jamMulaiRencana;
          final jamB = items
              .firstWhere(
                  (p) => _getSesiLabel(p.jamMulaiRencana) == b.key)
              .jamMulaiRencana;
          return jamA.compareTo(jamB);
        }),
    );
  }

  String _getSesiLabel(String jamMulai) {
    final parts = jamMulai.split(':');
    final jam = int.tryParse(parts.isNotEmpty ? parts[0] : '0') ?? 0;
    if (jam < 11) return 'Pagi (s/d 11:00)';
    if (jam < 15) return 'Siang (11:00–15:00)';
    if (jam < 18) return 'Sore (15:00–18:00)';
    return 'Malam (18:00+)';
  }

  Future<void> _showEditJamDialog(PenugasanModel penugasan) async {
    final parts = penugasan.jamMulaiRencana.split(':');
    final partsSel = penugasan.jamSelesaiRencana.split(':');
    TimeOfDay jamMulai = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 7,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    TimeOfDay jamSelesai = TimeOfDay(
      hour: int.tryParse(partsSel[0]) ?? 8,
      minute: int.tryParse(partsSel.length > 1 ? partsSel[1] : '0') ?? 0,
    );
    final pickedMulai = await showTimePicker(
      context: context,
      initialTime: jamMulai,
      helpText: 'Jam Mulai',
    );
    if (pickedMulai == null || !mounted) return;
    jamMulai = pickedMulai;
    final pickedSelesai = await showTimePicker(
      context: context,
      initialTime: jamSelesai,
      helpText: 'Jam Selesai',
    );
    if (pickedSelesai == null || !mounted) return;
    jamSelesai = pickedSelesai;
    final jamMulaiStr =
        '${jamMulai.hour.toString().padLeft(2, '0')}:${jamMulai.minute.toString().padLeft(2, '0')}';
    final jamSelesaiStr =
        '${jamSelesai.hour.toString().padLeft(2, '0')}:${jamSelesai.minute.toString().padLeft(2, '0')}';
    try {
      await _service.updateJam(
        id: penugasan.id,
        jamMulaiRencana: jamMulaiStr,
        jamSelesaiRencana: jamSelesaiStr,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Jam berhasil diperbarui.'),
              backgroundColor: Colors.green),
        );
        _load();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _confirmHapus(PenugasanModel penugasan) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Penugasan?'),
        content: Text(
          'Penugasan "${penugasan.area?.namaArea ?? 'Area #${penugasan.idArea}'}" '
          'pada ${penugasan.jamMulaiRencana}–${penugasan.jamSelesaiRencana} '
          'akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (konfirmasi != true || !mounted) return;
    try {
      await _service.delete(penugasan.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Penugasan berhasil dihapus.'),
              backgroundColor: Colors.green),
        );
        _load();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSupervisor = context.watch<AuthProvider>().isSupervisor;

    return Scaffold(
      // ── FAB — hanya 1 tombol + untuk buat manual ──
      floatingActionButton: isSupervisor
          ? FloatingActionButton(
              heroTag: 'fab_manual',
              backgroundColor: const Color(0xFF1565C0),
              foregroundColor: Colors.white,
              tooltip: 'Buat Penugasan Manual',
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const PenugasanFormScreen()),
                );
                if (result == true) _load();
              },
              child: const Icon(Icons.add),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Text(_error!))
                : Column(
                    children: [
                      // ── Header: tanggal + tombol jadwal otomatis ──
                      Container(
                        color: Colors.white,
                        padding:
                            const EdgeInsets.fromLTRB(16, 10, 16, 10),
                        child: Row(
                          children: [
                            // Pilih tanggal
                            Expanded(
                              child: InkWell(
                                onTap: _pickTanggal,
                                borderRadius: BorderRadius.circular(8),
                                child: Row(
                                  children: [
                                    const Icon(Icons.calendar_today,
                                        size: 16,
                                        color: Color(0xFF1565C0)),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        DateFormat('EEE, dd MMM yyyy',
                                                'id')
                                            .format(_tanggalFilter),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: Color(0xFF1565C0),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.edit,
                                        size: 13,
                                        color: Color(0xFF1565C0)),
                                  ],
                                ),
                              ),
                            ),
                            // Tombol hari ini
                            if (DateFormat('yyyy-MM-dd')
                                    .format(_tanggalFilter) !=
                                DateFormat('yyyy-MM-dd')
                                    .format(DateTime.now()))
                              TextButton(
                                onPressed: () {
                                  setState(() =>
                                      _tanggalFilter = DateTime.now());
                                  _load();
                                },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text('Hari ini',
                                    style: TextStyle(fontSize: 12)),
                              ),
                          ],
                        ),
                      ),

                      // ── Banner statistik (hanya supervisor) ──
                      if (isSupervisor && _list.isNotEmpty)
                        _BannerStatistik(
                          total: _list.length,
                          belum: _totalBelum,
                          proses: _totalProses,
                          selesai: _totalSelesai,
                          tanggal: _tanggalFilter,
                        ),

                      const Divider(height: 1),

                      // ── Filter segmented ──
                      _FilterBar(
                        selected: _filterStatus,
                        onChanged: (s) =>
                            setState(() => _filterStatus = s),
                        total: _list.length,
                        counts: {
                          'dijadwalkan': _totalBelum,
                          'dikerjakan': _totalProses,
                          'selesai': _totalSelesai,
                        },
                      ),

                      // ── List ──
                      Expanded(
                        child: _filteredList.isEmpty
                            ? const Center(
                                child: Text('Tidak ada penugasan.',
                                    style:
                                        TextStyle(color: Colors.black45)))
                            : _buildGroupedList(isSupervisor),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildGroupedList(bool isSupervisor) {
    final grouped = _groupBySesi(_filteredList);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
      children: [
        for (final entry in grouped.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Row(
              children: [
                Text(
                  entry.key,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${entry.value.length}',
                    style: const TextStyle(
                        fontSize: 11, color: Colors.black54),
                  ),
                ),
              ],
            ),
          ),
          ...entry.value.map(
            (p) => _PenugasanTile(
              penugasan: p,
              isPetugas: !isSupervisor,
              onBuatLaporan: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        LaporanPekerjaanFormScreen(penugasan: p),
                  ),
                );
                if (result == true) _load();
              },
              onEdit: isSupervisor ? () => _showEditJamDialog(p) : null,
              onDelete:
                  isSupervisor ? () => _confirmHapus(p) : null,
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Banner statistik supervisor ─────────────────────────────

class _BannerStatistik extends StatelessWidget {
  final int total;
  final int belum;
  final int proses;
  final int selesai;
  final DateTime tanggal;

  const _BannerStatistik({
    required this.total,
    required this.belum,
    required this.proses,
    required this.selesai,
    required this.tanggal,
  });

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : selesai / total;
    final tersisa = total - selesai;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1565C0).withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Ringkasan ${DateFormat('dd MMM', 'id').format(tanggal)}',
                style: const TextStyle(
                    color: Colors.white70, fontSize: 12),
              ),
              const Spacer(),
              Text(
                '$total tugas',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _StatBox(label: 'Belum', nilai: '$belum',
                  ikon: Icons.radio_button_unchecked),
              const SizedBox(width: 8),
              _StatBox(label: 'Proses', nilai: '$proses',
                  ikon: Icons.pending_outlined),
              const SizedBox(width: 8),
              _StatBox(label: 'Selesai', nilai: '$selesai',
                  ikon: Icons.check_circle_outline),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.white30,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                    minHeight: 5,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                tersisa > 0 ? '$tersisa tersisa' : 'Semua selesai!',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String nilai;
  final IconData ikon;

  const _StatBox(
      {required this.label, required this.nilai, required this.ikon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Icon(ikon, color: Colors.white, size: 15),
            const SizedBox(height: 2),
            Text(nilai,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            Text(label,
                style: const TextStyle(
                    color: Colors.white70, fontSize: 10)),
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
  final int total;
  final Map<String, int> counts;

  const _FilterBar({
    required this.selected,
    required this.onChanged,
    required this.total,
    required this.counts,
  });

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF1565C0);
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          _chip(context, null, 'Semua', total, blue),
          const SizedBox(width: 6),
          _chip(context, 'dijadwalkan', 'Belum',
              counts['dijadwalkan'] ?? 0, Colors.grey.shade600),
          const SizedBox(width: 6),
          _chip(context, 'dikerjakan', 'Proses',
              counts['dikerjakan'] ?? 0, const Color(0xFFF9A825)),
          const SizedBox(width: 6),
          _chip(context, 'selesai', 'Selesai',
              counts['selesai'] ?? 0, Colors.green.shade600),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String? value, String label,
      int count, Color color) {
    final isSelected = selected == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding:
              const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? color
                : color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: isSelected
                    ? color
                    : color.withValues(alpha: 0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : color,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.9)
                      : color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Tile compact ─────────────────────────────────────────────

class _PenugasanTile extends StatelessWidget {
  final PenugasanModel penugasan;
  final bool isPetugas;
  final VoidCallback onBuatLaporan;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PenugasanTile({
    required this.penugasan,
    required this.isPetugas,
    required this.onBuatLaporan,
    this.onEdit,
    this.onDelete,
  });

  Color get _statusColor => switch (penugasan.statusPenugasan) {
        'dijadwalkan' => Colors.grey,
        'dikerjakan' => const Color(0xFFF9A825),
        'selesai' => Colors.green,
        _ => Colors.grey,
      };

  String get _statusLabel => switch (penugasan.statusPenugasan) {
        'dijadwalkan' => 'Belum',
        'dikerjakan' => 'Proses',
        'selesai' => 'Selesai',
        _ => penugasan.statusPenugasan,
      };

  IconData get _statusIcon => switch (penugasan.statusPenugasan) {
        'dijadwalkan' => Icons.radio_button_unchecked,
        'dikerjakan' => Icons.pending,
        'selesai' => Icons.check_circle,
        _ => Icons.help_outline,
      };

  @override
  Widget build(BuildContext context) {
    final bisaBuatLaporan =
        isPetugas && penugasan.statusPenugasan != 'selesai';
    final selesai = penugasan.statusPenugasan == 'selesai';

    return Card(
      margin: const EdgeInsets.only(bottom: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
            color: _statusColor.withValues(alpha: 0.25), width: 1),
      ),
      elevation: selesai ? 0 : 1,
      color: selesai ? Colors.grey.shade50 : Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            // Dot status kecil
            Icon(_statusIcon, color: _statusColor, size: 18),
            const SizedBox(width: 10),

            // Info utama
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    penugasan.area?.namaArea ??
                        'Area #${penugasan.idArea}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: selesai ? Colors.black38 : Colors.black87,
                      decoration:
                          selesai ? TextDecoration.lineThrough : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.access_time,
                          size: 11, color: Colors.black38),
                      const SizedBox(width: 3),
                      Text(
                        '${penugasan.jamMulaiRencana}–${penugasan.jamSelesaiRencana}',
                        style: const TextStyle(
                            fontSize: 11, color: Colors.black54),
                      ),
                      if (!isPetugas &&
                          penugasan.petugas != null) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.person,
                            size: 11, color: Colors.black38),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            penugasan.petugas!.namaLengkap,
                            style: const TextStyle(
                                fontSize: 11, color: Colors.black54),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (penugasan.area?.lokasi != null)
                    Text(
                      penugasan.area!.lokasi!,
                      style: const TextStyle(
                          fontSize: 10, color: Colors.black38),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),

            const SizedBox(width: 6),

            // Kanan: badge + menu
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: _statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color:
                                _statusColor.withValues(alpha: 0.4),
                            width: 0.8),
                      ),
                      child: Text(
                        _statusLabel,
                        style: TextStyle(
                          fontSize: 10,
                          color: _statusColor == Colors.grey
                              ? Colors.black54
                              : _statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!isPetugas &&
                        penugasan.statusPenugasan ==
                            'dijadwalkan') ...[
                      const SizedBox(width: 2),
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          iconSize: 18,
                          icon: const Icon(Icons.more_vert,
                              color: Colors.black45, size: 18),
                          onSelected: (value) {
                            if (value == 'edit') onEdit?.call();
                            if (value == 'delete') onDelete?.call();
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(children: [
                                Icon(Icons.access_time,
                                    size: 16,
                                    color: Color(0xFF1565C0)),
                                SizedBox(width: 10),
                                Text('Edit Jam'),
                              ]),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(children: [
                                Icon(Icons.delete_outline,
                                    size: 16, color: Colors.red),
                                SizedBox(width: 10),
                                Text('Hapus',
                                    style:
                                        TextStyle(color: Colors.red)),
                              ]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                if (bisaBuatLaporan) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 26,
                    child: FilledButton.icon(
                      onPressed: onBuatLaporan,
                      icon: const Icon(Icons.add_a_photo, size: 11),
                      label: Text(
                        penugasan.statusPenugasan == 'dikerjakan'
                            ? 'Selesai'
                            : 'Mulai',
                        style: const TextStyle(fontSize: 11),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            penugasan.statusPenugasan == 'dikerjakan'
                                ? const Color(0xFF1976D2)
                                : const Color(0xFF1565C0),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
