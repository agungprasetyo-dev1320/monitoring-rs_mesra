import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/services/rekap_service.dart';

/// Layar rekap — manajemen only.
class RekapScreen extends StatefulWidget {
  const RekapScreen({super.key});

  @override
  State<RekapScreen> createState() => _RekapScreenState();
}

class _RekapScreenState extends State<RekapScreen> with SingleTickerProviderStateMixin {
  final _service = RekapService();
  late final TabController _tabController;

  DateTime _dari = DateTime.now().subtract(const Duration(days: 30));
  DateTime _sampai = DateTime.now();

  Map<String, dynamic>? _ringkasanData;
  Map<String, dynamic>? _perAreaData;
  Map<String, dynamic>? _riwayatData;

  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String get _dariStr => DateFormat('yyyy-MM-dd').format(_dari);
  String get _sampaiStr => DateFormat('yyyy-MM-dd').format(_sampai);
  String get _dariLabel => DateFormat('dd MMM yyyy', 'id').format(_dari);
  String get _sampaiLabel => DateFormat('dd MMM yyyy', 'id').format(_sampai);

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _service.getRingkasan(dari: _dariStr, sampai: _sampaiStr),
        _service.getPerArea(dari: _dariStr, sampai: _sampaiStr),
        _service.getRiwayat(dari: _dariStr, sampai: _sampaiStr),
      ]);
      _ringkasanData = results[0];
      _perAreaData = results[1];
      _riwayatData = results[2];
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _dari, end: _sampai),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF1565C0)),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _dari = picked.start;
        _sampai = picked.end;
      });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rekap & Laporan'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Ringkasan'),
            Tab(text: 'Per Area'),
            Tab(text: 'Riwayat'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Filter tanggal
          InkWell(
            onTap: _pickDateRange,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: const Color(0xFFE3F2FD),
              child: Row(
                children: [
                  const Icon(Icons.date_range, color: Color(0xFF1565C0), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$_dariLabel  –  $_sampaiLabel',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                  ),
                  const Icon(Icons.edit, size: 16, color: Color(0xFF1565C0)),
                ],
              ),
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_error!),
                            const SizedBox(height: 8),
                            FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
                          ],
                        ),
                      )
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildRingkasan(),
                          _buildPerArea(),
                          _buildRiwayat(),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildRingkasan() {
    if (_ringkasanData == null) return const Center(child: Text('Tidak ada data.'));
    final d = _ringkasanData!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _StatCard(label: 'Total Penugasan', value: '${d['total'] ?? 0}', color: Colors.blue),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _StatCard(label: 'Dijadwalkan', value: '${d['dijadwalkan'] ?? 0}', color: Colors.orange)),
          const SizedBox(width: 8),
          Expanded(child: _StatCard(label: 'Dikerjakan', value: '${d['dikerjakan'] ?? 0}', color: Colors.blue)),
          const SizedBox(width: 8),
          Expanded(child: _StatCard(label: 'Selesai', value: '${d['selesai'] ?? 0}', color: Colors.green)),
        ]),
      ],
    );
  }

  Widget _buildPerArea() {
    final areas = _perAreaData?['areas'] as List<dynamic>? ?? [];
    if (areas.isEmpty) return const Center(child: Text('Tidak ada data per area.'));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: areas.length,
      itemBuilder: (_, i) {
        final a = areas[i] as Map<String, dynamic>;
        final total = a['total_penugasan'] as int? ?? 0;
        final selesai = a['penugasan_selesai'] as int? ?? 0;
        final kotor = a['laporan_area_kotor'] as int? ?? 0;
        return Card(
          margin: const EdgeInsets.only(bottom: 5),
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    a['nama_area'] as String? ?? '-',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                _MiniStat(label: 'Total', nilai: '$total', warna: const Color(0xFF1565C0)),
                const SizedBox(width: 6),
                _MiniStat(label: 'Selesai', nilai: '$selesai', warna: Colors.green),
                const SizedBox(width: 6),
                _MiniStat(label: 'Kotor', nilai: '$kotor', warna: Colors.orange),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRiwayat() {
    final riwayat = _riwayatData?['riwayat'] as List<dynamic>? ?? [];
    if (riwayat.isEmpty) {
      return const Center(child: Text('Tidak ada riwayat pada periode ini.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: riwayat.length,
      itemBuilder: (_, i) {
        final r = riwayat[i] as Map<String, dynamic>;
        final waktu = r['waktu_lapor'] != null
            ? DateFormat('dd MMM, HH:mm', 'id')
                .format(DateTime.parse(r['waktu_lapor'] as String).toLocal())
            : '-';
        return Card(
          margin: const EdgeInsets.only(bottom: 5),
          elevation: 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r['area'] as String? ?? '-',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${r['petugas'] ?? '-'}  ·  $waktu',
                        style: const TextStyle(
                            fontSize: 11, color: Colors.black45),
                      ),
                      if (r['catatan'] != null)
                        Text(
                          r['catatan'] as String,
                          style: const TextStyle(
                              fontSize: 11, color: Colors.black54),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String nilai;
  final Color warna;

  const _MiniStat({required this.label, required this.nilai, required this.warna});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(nilai,
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.bold, color: warna)),
        Text(label,
            style: const TextStyle(fontSize: 9, color: Colors.black45)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
