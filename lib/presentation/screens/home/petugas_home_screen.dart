import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../data/models/laporan_area_kotor_model.dart';
import '../../../data/models/laporan_pekerjaan_model.dart';
import '../../../data/models/penugasan_model.dart';
import '../../../data/services/laporan_area_kotor_service.dart';
import '../../../data/services/laporan_pekerjaan_service.dart';
import '../../../data/services/penugasan_service.dart';
import '../../../providers/auth_provider.dart';
import '../area/qr_scanner_screen.dart';
import '../laporan_area_kotor/laporan_area_kotor_detail_screen.dart';
import '../laporan_pekerjaan/laporan_pekerjaan_detail_screen.dart';
import '../laporan_pekerjaan/laporan_pekerjaan_form_screen.dart';

// ─────────────────────────────────────────────────────────────
// Sesi kerja
// ─────────────────────────────────────────────────────────────

class _Sesi {
  final String nama;
  final IconData ikon;
  final Color warna;
  final int jamMulai;
  final int jamSelesai;

  const _Sesi({
    required this.nama,
    required this.ikon,
    required this.warna,
    required this.jamMulai,
    required this.jamSelesai,
  });

  bool get aktif {
    final h = DateTime.now().hour;
    return h >= jamMulai && h < jamSelesai;
  }

  bool cocok(PenugasanModel p) {
    final parts = p.jamMulaiRencana.split(':');
    final h = int.tryParse(parts[0]) ?? -1;
    return h >= jamMulai && h < jamSelesai;
  }

  String get labelJam =>
      '${jamMulai.toString().padLeft(2, '0')}:00 – '
      '${jamSelesai == 24 ? '00' : jamSelesai.toString().padLeft(2, '0')}:00';
}

const _sesiList = [
  _Sesi(nama: 'Pagi',  ikon: Icons.wb_sunny_outlined,   warna: Color(0xFF1565C0), jamMulai: 6,  jamSelesai: 12),
  _Sesi(nama: 'Siang', ikon: Icons.wb_sunny,             warna: Color(0xFF1565C0), jamMulai: 12, jamSelesai: 18),
  _Sesi(nama: 'Malam', ikon: Icons.nights_stay_outlined, warna: Color(0xFF1565C0), jamMulai: 18, jamSelesai: 24),
];

// ─────────────────────────────────────────────────────────────
// Shell
// ─────────────────────────────────────────────────────────────

class PetugasHomeScreen extends StatefulWidget {
  const PetugasHomeScreen({super.key});
  @override
  State<PetugasHomeScreen> createState() => _PetugasHomeScreenState();
}

class _PetugasHomeScreenState extends State<PetugasHomeScreen>
    with SingleTickerProviderStateMixin {
  late Timer _timer;
  late TabController _tabController;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _timer.cancel();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    // Kalau bukan di tab pertama, kembali ke tab Tugas
    if (_tabController.index != 0) {
      _tabController.animateTo(0);
      return false;
    }
    // Sudah di tab Tugas → tanya konfirmasi keluar
    final keluar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Aplikasi?'),
        content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    return keluar ?? false;
  }

  String get _sapaan {
    final h = _now.hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F6FA),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1565C0),
          foregroundColor: Colors.white,
          elevation: 0,
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$_sapaan,',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.white70)),
                    Text(
                      user?.namaLengkap ?? 'Petugas',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottom: TabBar(
            controller: _tabController,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            tabs: const [
              Tab(icon: Icon(Icons.today, size: 18), text: 'Tugas Hari Ini'),
              Tab(icon: Icon(Icons.warning_amber, size: 18), text: 'Area Kotor'),
              Tab(icon: Icon(Icons.history, size: 18), text: 'Riwayat'),
            ],
          ),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) {
                if (v == 'logout') context.read<AuthProvider>().logout();
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  enabled: false,
                  child: Text(user?.namaLengkap ?? '',
                      style:
                          const TextStyle(fontWeight: FontWeight.bold)),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                    value: 'logout', child: Text('Logout')),
              ],
            ),
          ],
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _TugasTab(now: _now),
            const _AreaKotorTab(),
            const _RiwayatTab(),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// TAB 1 — Tugas Hari Ini
// ─────────────────────────────────────────────────────────────

class _TugasTab extends StatefulWidget {
  final DateTime now;
  const _TugasTab({required this.now});
  @override
  State<_TugasTab> createState() => _TugasTabState();
}

class _TugasTabState extends State<_TugasTab>
    with AutomaticKeepAliveClientMixin {
  final _svc = PenugasanService();
  List<PenugasanModel> _list = [];
  bool _loading = true;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final all = await _svc.getSaya();
      final today = DateTime.now();
      _list = all
          .where((p) =>
              p.tanggalTugas.year == today.year &&
              p.tanggalTugas.month == today.month &&
              p.tanggalTugas.day == today.day)
          .toList()
        ..sort((a, b) => a.jamMulaiRencana.compareTo(b.jamMulaiRencana));
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Error: $e';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Sesi aktif saat ini
  _Sesi get _sesiAktif => _sesiList.firstWhere(
        (s) => s.aktif,
        orElse: () => _sesiList[0],
      );

  // Statistik cepat
  int get _total => _list.length;
  int get _selesai => _list.where((p) => p.statusPenugasan == 'selesai').length;
  int get _dikerjakan =>
      _list.where((p) => p.statusPenugasan == 'dikerjakan').length;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 40),
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    final sesi = _sesiAktif;

    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          // ── Banner sesi + statistik ──
          SliverToBoxAdapter(child: _BannerSesi(sesi: sesi, now: widget.now,
              total: _total, selesai: _selesai, dikerjakan: _dikerjakan)),

          // ── Tombol scan QR ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const QrScannerScreen()),
                ).then((_) => _load()),
                icon: const Icon(Icons.qr_code_scanner, size: 18),
                label: const Text('Scan QR Area'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1565C0),
                  side: const BorderSide(color: Color(0xFF1565C0)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ),

          if (_list.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Text('Tidak ada tugas hari ini 😊',
                    style: TextStyle(color: Colors.black45)),
              ),
            )
          else
            // ── Daftar per sesi ──
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate(
                  _buildList(context),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildList(BuildContext context) {
    final result = <Widget>[];

    for (final sesi in _sesiList) {
      final tugas = _list.where((p) => sesi.cocok(p)).toList();
      if (tugas.isEmpty) continue;

      // Label sesi
      result.add(_LabelSesi(sesi: sesi));

      // Tiap tugas — 1 tile compact
      for (final p in tugas) {
        result.add(_TugasTile(
          penugasan: p,
          onTap: () async {
            final ok = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                  builder: (_) => LaporanPekerjaanFormScreen(penugasan: p)),
            );
            if (ok == true) _load();
          },
        ));
      }
      result.add(const SizedBox(height: 4));
    }

    return result;
  }
}

// ─────────────────────────────────────────────────────────────
// Banner sesi aktif
// ─────────────────────────────────────────────────────────────

class _BannerSesi extends StatelessWidget {
  final _Sesi sesi;
  final DateTime now;
  final int total;
  final int selesai;
  final int dikerjakan;

  const _BannerSesi({
    required this.sesi,
    required this.now,
    required this.total,
    required this.selesai,
    required this.dikerjakan,
  });

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : selesai / total;
    final tersisa = total - selesai;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF1565C0), const Color(0xFF1976D2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1565C0).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris atas: tanggal + sesi
          Row(
            children: [
              Text(
                'Sesi ${sesi.nama}  •  ${sesi.labelJam}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const Spacer(),
              Text(
                DateFormat('dd MMM', 'id').format(now),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Statistik 3 kotak
          Row(
            children: [
              _StatBox(label: 'Total', nilai: '$total', ikon: Icons.list_alt),
              const SizedBox(width: 8),
              _StatBox(label: 'Proses', nilai: '$dikerjakan', ikon: Icons.pending),
              const SizedBox(width: 8),
              _StatBox(label: 'Selesai', nilai: '$selesai', ikon: Icons.check_circle_outline),
            ],
          ),

          const SizedBox(height: 12),

          // Progress bar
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
                    minHeight: 6,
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
            Icon(ikon, color: Colors.white, size: 16),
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

// ─────────────────────────────────────────────────────────────
// Label sesi (pemisah daftar)
// ─────────────────────────────────────────────────────────────

class _LabelSesi extends StatelessWidget {
  final _Sesi sesi;
  const _LabelSesi({required this.sesi});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 2),
      child: Row(
        children: [
          Text(
            'Sesi ${sesi.nama}  •  ${sesi.labelJam}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: sesi.aktif ? const Color(0xFF1565C0) : Colors.black38,
            ),
          ),
          if (sesi.aktif) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFF1565C0),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('AKTIF',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Tile tugas — compact 1 baris, tap untuk buat laporan
// ─────────────────────────────────────────────────────────────

class _TugasTile extends StatelessWidget {
  final PenugasanModel penugasan;
  final VoidCallback onTap;

  const _TugasTile({
    required this.penugasan,
    required this.onTap,
  });

  Color get _dotColor => switch (penugasan.statusPenugasan) {
        'dijadwalkan' => Colors.grey,
        'dikerjakan'  => const Color(0xFFF9A825), // kuning
        'selesai'     => Colors.green,
        _             => Colors.grey,
      };

  IconData get _statusIcon => switch (penugasan.statusPenugasan) {
        'dijadwalkan' => Icons.radio_button_unchecked,
        'dikerjakan'  => Icons.pending_outlined,
        'selesai'     => Icons.check_circle,
        _             => Icons.help_outline,
      };

  String get _statusLabel => switch (penugasan.statusPenugasan) {
        'dijadwalkan' => 'Mulai',
        'dikerjakan'  => 'Selesai',
        'selesai'     => 'Selesai',
        _             => penugasan.statusPenugasan,
      };

  bool get _selesai => penugasan.statusPenugasan == 'selesai';

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      elevation: !_selesai ? 1.5 : 0.5,
      color: _selesai ? Colors.grey[50] : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: _selesai
              ? Colors.grey.withValues(alpha: 0.15)
              : const Color(0xFF1565C0).withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _selesai ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              // Dot status
              Icon(_statusIcon, color: _dotColor, size: 20),
              const SizedBox(width: 10),

              // Nama area + jam
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      penugasan.area?.namaArea ?? 'Area #${penugasan.idArea}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _selesai ? Colors.black38 : Colors.black87,
                        decoration:
                            _selesai ? TextDecoration.lineThrough : null,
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
                          '${penugasan.jamMulaiRencana} – ${penugasan.jamSelesaiRencana}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black45,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (penugasan.area?.lokasi != null) ...[
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              penugasan.area!.lokasi!,
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.black38),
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

              // Badge status atau tombol aksi
              if (_selesai)
                const Icon(Icons.check_circle, color: Colors.green, size: 20)
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: penugasan.statusPenugasan == 'dikerjakan'
                        ? const Color(0xFF1976D2)
                        : const Color(0xFF1565C0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _statusLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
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

// ─────────────────────────────────────────────────────────────
// TAB 2 — Area Kotor (laporan dari supervisor)
// ─────────────────────────────────────────────────────────────

class _AreaKotorTab extends StatefulWidget {
  const _AreaKotorTab();

  @override
  State<_AreaKotorTab> createState() => _AreaKotorTabState();
}

class _AreaKotorTabState extends State<_AreaKotorTab>
    with AutomaticKeepAliveClientMixin {
  final _svc = LaporanAreaKotorService();
  List<LaporanAreaKotorModel> _list = [];
  bool _loading = true;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _svc.getSaya();
      if (mounted) setState(() => _list = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int get _tugasBaru =>
      _list.where((l) => l.statusTindakLanjut == 'baru').length;
  int get _diproses =>
      _list.where((l) => l.statusTindakLanjut == 'diproses').length;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 40),
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    final userId = context.read<AuthProvider>().currentUser?.id;

    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          // ── Summary banner ──
          if (_list.isNotEmpty)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE53935), Color(0xFFEF9A9A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber,
                        color: Colors.white, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_list.length} Penugasan Area Kotor',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$_tugasBaru baru  •  $_diproses diproses',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),


          if (_list.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Text(
                  'Tidak ada penugasan area kotor.',
                  style: TextStyle(color: Colors.black45),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) {
                    final laporan = _list[i];
                    final bisaKirimFoto = laporan.idPetugasDitugaskan == userId &&
                        laporan.perluFotoBersih;

                    return _AreaKotorPetugasTile(
                      laporan: laporan,
                      bisaKirimFoto: bisaKirimFoto,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LaporanAreaKotorDetailScreen(
                              laporanId: laporan.id),
                        ),
                      ).then((_) => _load()),
                    );
                  },
                  childCount: _list.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Tile area kotor untuk petugas ───────────────────────────

class _AreaKotorPetugasTile extends StatelessWidget {
  final LaporanAreaKotorModel laporan;
  final bool bisaKirimFoto;
  final VoidCallback onTap;

  const _AreaKotorPetugasTile({
    required this.laporan,
    required this.bisaKirimFoto,
    required this.onTap,
  });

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

  Color get _prioritasColor => switch (laporan.prioritas) {
        'tinggi' => Colors.red,
        'normal' => Colors.orange,
        'rendah' => Colors.green,
        _ => Colors.grey,
      };

  @override
  Widget build(BuildContext context) {
    final selesai = laporan.statusTindakLanjut == 'selesai';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: selesai ? 0.5 : 2,
      color: selesai ? Colors.grey[50] : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: _statusColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              // Ikon prioritas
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

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            laporan.area?.namaArea ?? 'Area #${laporan.idArea}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (laporan.dariSupervisor) ...[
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
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Badge kanan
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
                  if (bisaKirimFoto) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Kirim Foto',
                        style: TextStyle(
                            fontSize: 9,
                            color: Colors.green,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  if (laporan.sudahAdaFotoBersih) ...[
                    const SizedBox(height: 4),
                    const Icon(Icons.check_circle,
                        color: Colors.green, size: 16),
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

// ─────────────────────────────────────────────────────────────
// TAB 3 — Riwayat
// ─────────────────────────────────────────────────────────────

class _RiwayatTab extends StatefulWidget {
  const _RiwayatTab();
  @override
  State<_RiwayatTab> createState() => _RiwayatTabState();
}

class _RiwayatTabState extends State<_RiwayatTab>
    with AutomaticKeepAliveClientMixin {
  final _svc = LaporanPekerjaanService();
  List<LaporanPekerjaanModel> _list = [];
  bool _loading = true;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _svc.getSaya();
      if (mounted) setState(() => _list = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _hapus(LaporanPekerjaanModel laporan) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan?'),
        content: Text(
          'Laporan untuk "${laporan.penugasan?.area?.namaArea ?? 'area ini'}" '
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
    if (konfirmasi != true) return;

    try {
      await _svc.delete(laporan.id);
      _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan berhasil dihapus.'),
            backgroundColor: Colors.green,
          ),
        );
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
    super.build(context);
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.error_outline, color: Colors.red, size: 40),
        const SizedBox(height: 8),
        Text(_error!, style: const TextStyle(color: Colors.red)),
        TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi')),
      ]));
    }
    if (_list.isEmpty) {
      return const Center(
        child: Text('Belum ada laporan.',
            style: TextStyle(color: Colors.black45)),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _list.length,
        itemBuilder: (_, i) {
          final laporan = _list[i];
          final bisaHapus = laporan.statusLaporan == 'menunggu';

          return Dismissible(
            key: ValueKey(laporan.id),
            direction: bisaHapus
                ? DismissDirection.endToStart
                : DismissDirection.none,
            background: Container(
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.delete, color: Colors.white, size: 24),
                  SizedBox(height: 2),
                  Text('Hapus',
                      style:
                          TextStyle(color: Colors.white, fontSize: 11)),
                ],
              ),
            ),
            confirmDismiss: (_) async {
              await _hapus(laporan);
              return false; // kita handle sendiri di _hapus
            },
            child: _RiwayatTile(
              laporan: laporan,
              bisaHapus: bisaHapus,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LaporanPekerjaanDetailScreen(
                      laporanId: laporan.id),
                ),
              ).then((_) => _load()),
              onHapus: () => _hapus(laporan),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Tile riwayat laporan — compact
// ─────────────────────────────────────────────────────────────

class _RiwayatTile extends StatelessWidget {
  final LaporanPekerjaanModel laporan;
  final bool bisaHapus;
  final VoidCallback onTap;
  final VoidCallback onHapus;

  const _RiwayatTile({
    required this.laporan,
    required this.bisaHapus,
    required this.onTap,
    required this.onHapus,
  });

  Color get _c => switch (laporan.statusLaporan) {
        'menunggu'     => Colors.orange,
        'disetujui'    => Colors.green,
        'minta_revisi' => Colors.blue,
        'ditolak'      => Colors.red,
        _              => Colors.grey,
      };

  String get _lbl => switch (laporan.statusLaporan) {
        'menunggu'     => 'Menunggu',
        'disetujui'    => 'Disetujui',
        'minta_revisi' => 'Revisi',
        'ditolak'      => 'Ditolak',
        _              => laporan.statusLaporan,
      };

  @override
  Widget build(BuildContext context) {
    final waktu = DateFormat('dd MMM, HH:mm', 'id')
        .format(laporan.waktuLapor.toLocal());

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      elevation: 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: _c.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: _c.withValues(alpha: 0.12),
                child: Icon(Icons.description, color: _c, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      laporan.penugasan?.area?.namaArea ??
                          'Laporan #${laporan.id}',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(waktu,
                        style: const TextStyle(
                            fontSize: 11, color: Colors.black45)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // Badge status
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _c.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_lbl,
                        style: TextStyle(
                            fontSize: 11,
                            color: _c,
                            fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 2),
                  Text('${laporan.foto.length} foto',
                      style: const TextStyle(
                          fontSize: 10, color: Colors.black38)),
                ],
              ),
              // Tombol hapus (hanya jika masih menunggu)
              if (bisaHapus) ...[
                const SizedBox(width: 6),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: Colors.red),
                    tooltip: 'Hapus',
                    onPressed: onHapus,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
