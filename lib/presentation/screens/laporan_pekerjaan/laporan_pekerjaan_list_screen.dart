import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/laporan_pekerjaan_model.dart';
import '../../../data/services/laporan_pekerjaan_service.dart';
import '../../../providers/auth_provider.dart';
import 'laporan_pekerjaan_detail_screen.dart';

class LaporanPekerjaanListScreen extends StatefulWidget {
  const LaporanPekerjaanListScreen({super.key});

  @override
  State<LaporanPekerjaanListScreen> createState() => _LaporanPekerjaanListScreenState();
}

class _LaporanPekerjaanListScreenState extends State<LaporanPekerjaanListScreen> {
  final _service = LaporanPekerjaanService();
  List<LaporanPekerjaanModel> _list = [];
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Pekerjaan'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Text(_error!))
                : _list.isEmpty
                    ? const Center(child: Text('Belum ada laporan.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _list.length,
                        itemBuilder: (context, index) {
                          final laporan = _list[index];
                          return _LaporanCard(
                            laporan: laporan,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => LaporanPekerjaanDetailScreen(laporanId: laporan.id),
                              ),
                            ).then((_) => _load()),
                          );
                        },
                      ),
      ),
    );
  }
}

class _LaporanCard extends StatelessWidget {
  final LaporanPekerjaanModel laporan;
  final VoidCallback onTap;

  const _LaporanCard({required this.laporan, required this.onTap});

  Color get _statusColor => switch (laporan.statusLaporan) {
        'menunggu'     => Colors.orange,
        'disetujui'    => Colors.green,
        'minta_revisi' => Colors.blue,
        'ditolak'      => Colors.red,
        _              => Colors.grey,
      };

  String get _statusLabel => switch (laporan.statusLaporan) {
        'menunggu'     => 'Menunggu',
        'disetujui'    => 'Disetujui ✓',
        'minta_revisi' => 'Revisi',
        'ditolak'      => 'Ditolak',
        _              => laporan.statusLaporan,
      };

  @override
  Widget build(BuildContext context) {
    final waktu = DateFormat('dd MMM yyyy, HH:mm', 'id')
        .format(laporan.waktuLapor.toLocal());

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: _statusColor.withValues(alpha: 0.3), width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: _statusColor.withValues(alpha: 0.12),
                child: Icon(Icons.description, color: _statusColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      laporan.penugasan?.area?.namaArea ??
                          'Laporan #${laporan.id}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    if (laporan.petugas != null)
                      Text(
                        laporan.petugas!.namaLengkap,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54),
                      ),
                    Text(
                      '$waktu  •  ${laporan.foto.length} foto',
                      style: const TextStyle(
                          fontSize: 11, color: Colors.black45),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    color: _statusColor,
                    fontWeight: FontWeight.bold,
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
