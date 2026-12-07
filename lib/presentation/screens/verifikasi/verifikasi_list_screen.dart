import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/laporan_pekerjaan_model.dart';
import '../../../data/services/laporan_pekerjaan_service.dart';
import '../../../data/services/verifikasi_service.dart';
import 'verifikasi_form_screen.dart';

/// Tab Verifikasi — 3 tab: Perlu Diverifikasi, Riwayat, Semua Laporan.
class VerifikasiListScreen extends StatelessWidget {
  const VerifikasiListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            color: const Color(0xFF1565C0),
            child: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              indicatorColor: Colors.white,
              tabs: [
                Tab(icon: Icon(Icons.pending_actions), text: 'Perlu Verifikasi'),
                Tab(icon: Icon(Icons.history), text: 'Riwayat'),
                Tab(icon: Icon(Icons.list_alt), text: 'Semua Laporan'),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [
                _PendingTab(),
                _RiwayatTab(),
                _SemuaLaporanTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// TAB 1 — Perlu Diverifikasi
// ─────────────────────────────────────────────────────────────

class _PendingTab extends StatefulWidget {
  const _PendingTab();

  @override
  State<_PendingTab> createState() => _PendingTabState();
}

class _PendingTabState extends State<_PendingTab>
    with AutomaticKeepAliveClientMixin {
  final _service = VerifikasiService();
  List<LaporanPekerjaanModel> _list = [];
  bool _isLoading = true;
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
      _isLoading = true;
      _error = null;
    });
    try {
      _list = await _service.getPendingLaporan();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Error: $e';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(
      onRefresh: _load,
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorView(message: _error!, onRetry: _load)
              : _list.isEmpty
                  ? const _EmptyView(
                      icon: Icons.check_circle_outline,
                      color: Colors.green,
                      message: 'Semua laporan sudah diverifikasi.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _list.length,
                      itemBuilder: (context, index) {
                        final laporan = _list[index];
                        return _PendingCard(
                          laporan: laporan,
                          onVerifikasi: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  VerifikasiFormScreen(laporan: laporan),
                            ),
                          ).then((_) => _load()),
                        );
                      },
                    ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// TAB 2 — Riwayat
// ─────────────────────────────────────────────────────────────

class _RiwayatTab extends StatefulWidget {
  const _RiwayatTab();

  @override
  State<_RiwayatTab> createState() => _RiwayatTabState();
}

class _RiwayatTabState extends State<_RiwayatTab>
    with AutomaticKeepAliveClientMixin {
  final _service = VerifikasiService();
  List<LaporanPekerjaanModel> _list = [];
  bool _isLoading = false;
  String? _error;

  // Filter mode: 'tanggal' | 'bulan' | 'tahun'
  String _filterMode = 'tanggal';
  DateTime _selectedDate = DateTime.now();
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  @override
  bool get wantKeepAlive => true;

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
      final df = DateFormat('yyyy-MM-dd');
      _list = await _service.getRiwayat(
        tanggal: _filterMode == 'tanggal' ? df.format(_selectedDate) : null,
        bulan: _filterMode == 'bulan' ? _selectedMonth : null,
        tahun: _filterMode != 'tanggal' ? _selectedYear : null,
      );
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Error: $e';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _load();
    }
  }

  String get _filterLabel {
    final df = DateFormat('dd MMM yyyy', 'id');
    if (_filterMode == 'tanggal') return df.format(_selectedDate);
    if (_filterMode == 'bulan') {
      return DateFormat('MMMM yyyy', 'id')
          .format(DateTime(_selectedYear, _selectedMonth));
    }
    return '$_selectedYear';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        // ── Filter bar ──
        Container(
          color: Colors.grey[100],
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            children: [
              // Pilih mode filter
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'tanggal', label: Text('Tanggal')),
                  ButtonSegment(value: 'bulan', label: Text('Bulan')),
                  ButtonSegment(value: 'tahun', label: Text('Tahun')),
                ],
                selected: {_filterMode},
                onSelectionChanged: (val) {
                  setState(() => _filterMode = val.first);
                  _load();
                },
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(height: 8),

              // Kontrol filter sesuai mode
              if (_filterMode == 'tanggal')
                _DateSelector(
                  label: _filterLabel,
                  onTap: _pickDate,
                  onPrev: () {
                    setState(() =>
                        _selectedDate = _selectedDate.subtract(const Duration(days: 1)));
                    _load();
                  },
                  onNext: _selectedDate.isBefore(DateTime.now()
                          .subtract(const Duration(days: 1)))
                      ? () {
                          setState(() => _selectedDate =
                              _selectedDate.add(const Duration(days: 1)));
                          _load();
                        }
                      : null,
                ),

              if (_filterMode == 'bulan')
                _DateSelector(
                  label: _filterLabel,
                  onTap: () async {
                    final now = DateTime.now();
                    // Pakai date picker, ambil bulan & tahunnya saja
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime(_selectedYear, _selectedMonth),
                      firstDate: DateTime(2020),
                      lastDate: now,
                    );
                    if (picked != null) {
                      setState(() {
                        _selectedMonth = picked.month;
                        _selectedYear = picked.year;
                      });
                      _load();
                    }
                  },
                  onPrev: () {
                    setState(() {
                      if (_selectedMonth == 1) {
                        _selectedMonth = 12;
                        _selectedYear--;
                      } else {
                        _selectedMonth--;
                      }
                    });
                    _load();
                  },
                  onNext: () {
                    final now = DateTime.now();
                    final isCurrentMonth = _selectedYear == now.year &&
                        _selectedMonth == now.month;
                    if (!isCurrentMonth) {
                      setState(() {
                        if (_selectedMonth == 12) {
                          _selectedMonth = 1;
                          _selectedYear++;
                        } else {
                          _selectedMonth++;
                        }
                      });
                      _load();
                    }
                  },
                ),

              if (_filterMode == 'tahun')
                _DateSelector(
                  label: _filterLabel,
                  onTap: null,
                  onPrev: () {
                    setState(() => _selectedYear--);
                    _load();
                  },
                  onNext: _selectedYear < DateTime.now().year
                      ? () {
                          setState(() => _selectedYear++);
                          _load();
                        }
                      : null,
                ),
            ],
          ),
        ),

        // ── Hasil ──
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _ErrorView(message: _error!, onRetry: _load)
                  : _list.isEmpty
                      ? _EmptyView(
                          icon: Icons.photo_library_outlined,
                          color: Colors.grey,
                          message: 'Belum ada laporan\npada $_filterLabel.',
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _list.length,
                            itemBuilder: (context, index) =>
                                _RiwayatCard(laporan: _list[index]),
                          ),
                        ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// TAB 3 — Semua Laporan
// ─────────────────────────────────────────────────────────────

class _SemuaLaporanTab extends StatefulWidget {
  const _SemuaLaporanTab();

  @override
  State<_SemuaLaporanTab> createState() => _SemuaLaporanTabState();
}

class _SemuaLaporanTabState extends State<_SemuaLaporanTab>
    with AutomaticKeepAliveClientMixin {
  final _service = LaporanPekerjaanService();
  List<LaporanPekerjaanModel> _list = [];
  bool _isLoading = true;
  String? _error;
  String _filterStatus = 'semua';

  static const _statusFilter = [
    ('semua', 'Semua'),
    ('menunggu', 'Menunggu'),
    ('disetujui', 'Disetujui'),
    ('minta_revisi', 'Revisi'),
    ('ditolak', 'Ditolak'),
  ];

  @override
  bool get wantKeepAlive => true;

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
      final all = await _service.getAll();
      _list = _filterStatus == 'semua'
          ? all
          : all.where((l) => l.statusLaporan == _filterStatus).toList();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Error: $e';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _statusColor(String status) => switch (status) {
        'menunggu' => Colors.orange,
        'disetujui' => Colors.green,
        'minta_revisi' => Colors.blue,
        'ditolak' => Colors.red,
        _ => Colors.grey,
      };

  String _statusLabel(String status) => switch (status) {
        'menunggu' => 'Menunggu',
        'disetujui' => 'Disetujui',
        'minta_revisi' => 'Revisi',
        'ditolak' => 'Ditolak',
        _ => status,
      };

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        // Filter chips
        Container(
          color: Colors.grey[100],
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _statusFilter.map((f) {
                final (value, label) = f;
                final isSelected = _filterStatus == value;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(label),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() => _filterStatus = value);
                      _load();
                    },
                    selectedColor:
                        const Color(0xFF1565C0).withValues(alpha: 0.15),
                    checkmarkColor: const Color(0xFF1565C0),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? const Color(0xFF1565C0)
                          : Colors.black54,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        // List
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _ErrorView(message: _error!, onRetry: _load)
                  : _list.isEmpty
                      ? const _EmptyView(
                          icon: Icons.description_outlined,
                          color: Colors.grey,
                          message: 'Belum ada laporan.',
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _list.length,
                            itemBuilder: (context, index) {
                              final laporan = _list[index];
                              return _SemuaLaporanCard(
                                laporan: laporan,
                                statusColor: _statusColor(laporan.statusLaporan),
                                statusLabel: _statusLabel(laporan.statusLaporan),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Kartu kompak Tab 3 — Semua Laporan
// ─────────────────────────────────────────────────────────────

class _SemuaLaporanCard extends StatefulWidget {
  final LaporanPekerjaanModel laporan;
  final Color statusColor;
  final String statusLabel;

  const _SemuaLaporanCard({
    required this.laporan,
    required this.statusColor,
    required this.statusLabel,
  });

  @override
  State<_SemuaLaporanCard> createState() => _SemuaLaporanCardState();
}

class _SemuaLaporanCardState extends State<_SemuaLaporanCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final laporan = widget.laporan;
    final waktu = DateFormat('dd MMM yyyy, HH:mm', 'id')
        .format(laporan.waktuLapor.toLocal());

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: widget.statusColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Baris utama kompak ──
          InkWell(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor:
                        widget.statusColor.withValues(alpha: 0.12),
                    child: Icon(Icons.description,
                        color: widget.statusColor, size: 18),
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
                              fontWeight: FontWeight.w700, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            if (laporan.petugas != null) ...[
                              const Icon(Icons.person,
                                  size: 11, color: Colors.black38),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(laporan.petugas!.namaLengkap,
                                    style: const TextStyle(
                                        fontSize: 11, color: Colors.black54),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                              ),
                              const SizedBox(width: 8),
                            ],
                            const Icon(Icons.access_time,
                                size: 11, color: Colors.black38),
                            const SizedBox(width: 3),
                            Text(waktu,
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.black54)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: widget.statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      widget.statusLabel,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: widget.statusColor),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: Colors.black38,
                  ),
                ],
              ),
            ),
          ),

          // ── Detail foto (expand) ──
          if (_expanded && laporan.foto.isNotEmpty) ...[
            const Divider(height: 1),
            SizedBox(
              height: 90,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                itemCount: laporan.foto.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: CachedNetworkImage(
                    imageUrl: laporan.foto[i].url ?? '',
                    width: 74,
                    height: 74,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Container(
                      width: 74,
                      color: Colors.grey[200],
                      child: const Icon(Icons.broken_image),
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (_expanded && laporan.foto.isEmpty) const SizedBox(height: 4),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Widget pembantu
// ─────────────────────────────────────────────────────────────

class _DateSelector extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  const _DateSelector({
    required this.label,
    required this.onTap,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: onPrev,
          visualDensity: VisualDensity.compact,
        ),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1565C0).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_today,
                    size: 16, color: Color(0xFF1565C0)),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1565C0),
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: onNext,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

class _PendingCard extends StatefulWidget {
  final LaporanPekerjaanModel laporan;
  final VoidCallback onVerifikasi;

  const _PendingCard({required this.laporan, required this.onVerifikasi});

  @override
  State<_PendingCard> createState() => _PendingCardState();
}

class _PendingCardState extends State<_PendingCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final laporan = widget.laporan;
    final waktu = DateFormat('dd MMM yyyy, HH:mm', 'id')
        .format(laporan.waktuLapor.toLocal());

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Baris utama kompak ──
          InkWell(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(0xFFFFF3E0),
                    child: Icon(Icons.pending_actions, color: Colors.orange, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          laporan.penugasan?.area?.namaArea ?? 'Laporan #${laporan.id}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            if (laporan.petugas != null) ...[
                              const Icon(Icons.person, size: 11, color: Colors.black38),
                              const SizedBox(width: 3),
                              Text(laporan.petugas!.namaLengkap,
                                  style: const TextStyle(fontSize: 11, color: Colors.black54)),
                              const SizedBox(width: 8),
                            ],
                            const Icon(Icons.access_time, size: 11, color: Colors.black38),
                            const SizedBox(width: 3),
                            Text(waktu,
                                style: const TextStyle(fontSize: 11, color: Colors.black54)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (laporan.foto.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.photo, size: 11, color: Colors.black45),
                          const SizedBox(width: 3),
                          Text('${laporan.foto.length}',
                              style: const TextStyle(fontSize: 11, color: Colors.black45)),
                        ],
                      ),
                    ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: Colors.black38,
                  ),
                ],
              ),
            ),
          ),

          // ── Detail & foto (expand) ──
          if (_expanded) ...[
            if (laporan.foto.isNotEmpty) ...[
              const Divider(height: 1),
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  itemCount: laporan.foto.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: CachedNetworkImage(
                      imageUrl: laporan.foto[i].url ?? '',
                      width: 74,
                      height: 74,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        width: 74,
                        color: Colors.grey[200],
                        child: const Icon(Icons.broken_image),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: widget.onVerifikasi,
                  icon: const Icon(Icons.fact_check, size: 16),
                  label: const Text('Verifikasi Sekarang',
                      style: TextStyle(fontSize: 13)),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RiwayatCard extends StatefulWidget {
  final LaporanPekerjaanModel laporan;

  const _RiwayatCard({required this.laporan});

  @override
  State<_RiwayatCard> createState() => _RiwayatCardState();
}

class _RiwayatCardState extends State<_RiwayatCard> {
  bool _expanded = false;

  Color get _statusColor => switch (widget.laporan.statusLaporan) {
        'disetujui' => Colors.green,
        'minta_revisi' => Colors.blue,
        'ditolak' => Colors.red,
        _ => Colors.grey,
      };

  String get _statusLabel => switch (widget.laporan.statusLaporan) {
        'disetujui' => 'Disetujui',
        'minta_revisi' => 'Revisi',
        'ditolak' => 'Ditolak',
        _ => widget.laporan.statusLaporan,
      };

  @override
  Widget build(BuildContext context) {
    final laporan = widget.laporan;
    final waktu = DateFormat('dd MMM yyyy, HH:mm', 'id')
        .format(laporan.waktuLapor.toLocal());

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: _statusColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Baris utama kompak ──
          InkWell(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: _statusColor.withValues(alpha: 0.12),
                    child: Icon(Icons.description, color: _statusColor, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          laporan.penugasan?.area?.namaArea ?? 'Laporan #${laporan.id}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            if (laporan.petugas != null) ...[
                              const Icon(Icons.person, size: 11, color: Colors.black38),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(laporan.petugas!.namaLengkap,
                                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                              ),
                              const SizedBox(width: 8),
                            ],
                            const Icon(Icons.access_time, size: 11, color: Colors.black38),
                            const SizedBox(width: 3),
                            Text(waktu,
                                style: const TextStyle(fontSize: 11, color: Colors.black54)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _statusLabel,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _statusColor),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: Colors.black38,
                  ),
                ],
              ),
            ),
          ),

          // ── Detail (expand) ──
          if (_expanded) ...[
            const Divider(height: 1),
            if (laporan.foto.isNotEmpty)
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  itemCount: laporan.foto.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final url = laporan.foto[i].url ?? '';
                    return GestureDetector(
                      onTap: () => _lihatFoto(context,
                          laporan.foto.map((f) => f.url ?? '').toList(), i),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: CachedNetworkImage(
                          imageUrl: url,
                          width: 74,
                          height: 74,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(
                            width: 74,
                            color: Colors.grey[200],
                            child: const Icon(Icons.broken_image),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            if (laporan.verifikasi?.catatanVerifikasi != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.comment, size: 14, color: _statusColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          laporan.verifikasi!.catatanVerifikasi!,
                          style: TextStyle(fontSize: 12, color: _statusColor),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  void _lihatFoto(BuildContext context, List<String> urls, int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _FotoViewerScreen(urls: urls, initialIndex: initialIndex),
      ),
    );
  }
}

/// Full screen foto viewer
class _FotoViewerScreen extends StatefulWidget {
  final List<String> urls;
  final int initialIndex;

  const _FotoViewerScreen({required this.urls, required this.initialIndex});

  @override
  State<_FotoViewerScreen> createState() => _FotoViewerScreenState();
}

class _FotoViewerScreenState extends State<_FotoViewerScreen> {
  late final PageController _controller;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_current + 1} / ${widget.urls.length}'),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.urls.length,
        onPageChanged: (i) => setState(() => _current = i),
        itemBuilder: (_, i) => InteractiveViewer(
          child: Center(
            child: CachedNetworkImage(
              imageUrl: widget.urls[i],
              fit: BoxFit.contain,
              errorWidget: (_, __, ___) =>
                  const Icon(Icons.broken_image, color: Colors.white, size: 64),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;

  const _EmptyView(
      {required this.icon, required this.color, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: color.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
