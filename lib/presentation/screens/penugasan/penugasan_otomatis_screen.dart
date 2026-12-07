import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/area_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/area_service.dart';
import '../../../data/services/penugasan_service.dart';
import '../../../data/services/petugas_service.dart';

// ─────────────────────────────────────────────────────────────
// Konstanta warna
// ─────────────────────────────────────────────────────────────

const Color _kBiruUtama = Color(0xFF1565C0);
const Color _kAmberIgd = Color(0xFFF59E0B); // identitas IGD (bukan merah)

// ─────────────────────────────────────────────────────────────
// Model internal: satu slot jadwal
// ─────────────────────────────────────────────────────────────

class _SlotJadwal {
  final String namaAreaKey;
  final String labelArea;
  final String instruksiTemplate;
  String jamMulai;
  String jamSelesai;
  final String sesiKey; // 'pagi' | 'siang' | 'sore' | 'malam'

  int? idArea;
  AreaModel? area;

  _SlotJadwal({
    required this.namaAreaKey,
    required this.labelArea,
    required this.instruksiTemplate,
    required this.jamMulai,
    required this.jamSelesai,
    required this.sesiKey,
  });

  String get instruksi => '$instruksiTemplate (${jamMulai}–${jamSelesai})';

  int get _menitMulai {
    final parts = jamMulai.split(':');
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  }
}

// ─────────────────────────────────────────────────────────────
// Jadwal baku
// ─────────────────────────────────────────────────────────────

List<_SlotJadwal> _buildJadwalBaku() => [
      // ── Koridor Utama ──
      _SlotJadwal(namaAreaKey: 'Koridor Utama', labelArea: 'Koridor Utama',
          instruksiTemplate: 'Pembersihan koridor utama – sesi pagi ke-1',
          jamMulai: '07:00', jamSelesai: '07:45', sesiKey: 'pagi'),
      _SlotJadwal(namaAreaKey: 'Koridor Utama', labelArea: 'Koridor Utama',
          instruksiTemplate: 'Pembersihan koridor utama – sesi siang ke-2',
          jamMulai: '13:00', jamSelesai: '13:45', sesiKey: 'siang'),

      // ── Rawat Inap Kelas I ──
      _SlotJadwal(namaAreaKey: 'Ruang Rawat Inap Kelas I', labelArea: 'Rawat Inap I',
          instruksiTemplate: 'Pembersihan Rawat Inap Kelas I – sesi pagi ke-1',
          jamMulai: '07:30', jamSelesai: '08:00', sesiKey: 'pagi'),
      _SlotJadwal(namaAreaKey: 'Ruang Rawat Inap Kelas I', labelArea: 'Rawat Inap I',
          instruksiTemplate: 'Pembersihan Rawat Inap Kelas I – sesi siang ke-2',
          jamMulai: '13:30', jamSelesai: '14:00', sesiKey: 'siang'),

      // ── Rawat Inap Kelas II ──
      _SlotJadwal(namaAreaKey: 'Ruang Rawat Inap Kelas II', labelArea: 'Rawat Inap II',
          instruksiTemplate: 'Pembersihan Rawat Inap Kelas II – sesi pagi ke-1',
          jamMulai: '07:30', jamSelesai: '08:00', sesiKey: 'pagi'),
      _SlotJadwal(namaAreaKey: 'Ruang Rawat Inap Kelas II', labelArea: 'Rawat Inap II',
          instruksiTemplate: 'Pembersihan Rawat Inap Kelas II – sesi siang ke-2',
          jamMulai: '13:30', jamSelesai: '14:00', sesiKey: 'siang'),

      // ── Rawat Inap Kelas III ──
      _SlotJadwal(namaAreaKey: 'Ruang Rawat Inap Kelas III', labelArea: 'Rawat Inap III',
          instruksiTemplate: 'Pembersihan Rawat Inap Kelas III – sesi pagi ke-1',
          jamMulai: '07:30', jamSelesai: '08:00', sesiKey: 'pagi'),
      _SlotJadwal(namaAreaKey: 'Ruang Rawat Inap Kelas III', labelArea: 'Rawat Inap III',
          instruksiTemplate: 'Pembersihan Rawat Inap Kelas III – sesi siang ke-2',
          jamMulai: '13:30', jamSelesai: '14:00', sesiKey: 'siang'),

      // ── IGD (identitas amber, bukan merah) ──
      _SlotJadwal(namaAreaKey: 'Ruang IGD', labelArea: 'IGD',
          instruksiTemplate: 'Pembersihan ruangan IGD – sesi pagi ke-1',
          jamMulai: '07:00', jamSelesai: '07:30', sesiKey: 'pagi'),
      _SlotJadwal(namaAreaKey: 'Ruang IGD', labelArea: 'IGD',
          instruksiTemplate: 'Pembersihan ruangan IGD – sesi siang ke-2',
          jamMulai: '11:00', jamSelesai: '11:30', sesiKey: 'siang'),
      _SlotJadwal(namaAreaKey: 'Ruang IGD', labelArea: 'IGD',
          instruksiTemplate: 'Pembersihan ruangan IGD – sesi sore ke-3',
          jamMulai: '15:00', jamSelesai: '15:30', sesiKey: 'sore'),
      _SlotJadwal(namaAreaKey: 'Ruang IGD', labelArea: 'IGD',
          instruksiTemplate: 'Pembersihan ruangan IGD – sesi malam ke-4',
          jamMulai: '19:00', jamSelesai: '19:30', sesiKey: 'malam'),

      // ── Toilet Umum ──
      _SlotJadwal(namaAreaKey: 'Toilet Umum', labelArea: 'Toilet Umum',
          instruksiTemplate: 'Pembersihan toilet umum seluruh lantai – sesi pagi ke-1',
          jamMulai: '08:00', jamSelesai: '08:45', sesiKey: 'pagi'),
      _SlotJadwal(namaAreaKey: 'Toilet Umum', labelArea: 'Toilet Umum',
          instruksiTemplate: 'Pembersihan toilet umum seluruh lantai – sesi siang ke-2',
          jamMulai: '14:00', jamSelesai: '14:45', sesiKey: 'siang'),

      // ── ICU ──
      _SlotJadwal(namaAreaKey: 'Intensive Care Unit (ICU)', labelArea: 'ICU',
          instruksiTemplate: 'Pembersihan ruangan ICU – sesi pagi ke-1',
          jamMulai: '08:30', jamSelesai: '09:15', sesiKey: 'pagi'),
      _SlotJadwal(namaAreaKey: 'Intensive Care Unit (ICU)', labelArea: 'ICU',
          instruksiTemplate: 'Pembersihan ruangan ICU – sesi siang ke-2',
          jamMulai: '14:30', jamSelesai: '15:15', sesiKey: 'siang'),

      // ── NICU ──
      _SlotJadwal(namaAreaKey: 'NICU', labelArea: 'NICU',
          instruksiTemplate: 'Pembersihan ruangan NICU – sesi pagi ke-1',
          jamMulai: '08:30', jamSelesai: '09:00', sesiKey: 'pagi'),
      _SlotJadwal(namaAreaKey: 'NICU', labelArea: 'NICU',
          instruksiTemplate: 'Pembersihan ruangan NICU – sesi siang ke-2',
          jamMulai: '14:30', jamSelesai: '15:00', sesiKey: 'siang'),

      // ── VK ──
      _SlotJadwal(namaAreaKey: 'Verlos Kamer (VK)', labelArea: 'VK (Bersalin)',
          instruksiTemplate: 'Pembersihan ruangan VK – sesi pagi ke-1',
          jamMulai: '08:30', jamSelesai: '09:00', sesiKey: 'pagi'),
      _SlotJadwal(namaAreaKey: 'Verlos Kamer (VK)', labelArea: 'VK (Bersalin)',
          instruksiTemplate: 'Pembersihan ruangan VK – sesi siang ke-2',
          jamMulai: '14:30', jamSelesai: '15:00', sesiKey: 'siang'),

      // ── Sampah ──
      _SlotJadwal(namaAreaKey: 'Area Pengelolaan Sampah', labelArea: 'Sampah',
          instruksiTemplate: 'Pengambilan & pembuangan sampah – putaran pagi ke-1',
          jamMulai: '07:00', jamSelesai: '07:30', sesiKey: 'pagi'),
      _SlotJadwal(namaAreaKey: 'Area Pengelolaan Sampah', labelArea: 'Sampah',
          instruksiTemplate: 'Pengambilan & pembuangan sampah – putaran siang ke-2',
          jamMulai: '12:00', jamSelesai: '12:30', sesiKey: 'siang'),
      _SlotJadwal(namaAreaKey: 'Area Pengelolaan Sampah', labelArea: 'Sampah',
          instruksiTemplate: 'Pengambilan & pembuangan sampah – putaran sore ke-3',
          jamMulai: '17:00', jamSelesai: '17:30', sesiKey: 'sore'),
    ];

// ─────────────────────────────────────────────────────────────
// Urutan & label sesi
// ─────────────────────────────────────────────────────────────

const _sesiOrder = ['pagi', 'siang', 'sore', 'malam'];
const _sesiLabel = {
  'pagi':  'Pagi',
  'siang': 'Siang',
  'sore':  'Sore',
  'malam': 'Malam',
};

/// Batas sesi berdasarkan jam aktual:
/// pagi = 06:00–12:00, siang = 12:00–18:00,
/// sore = 18:00–22:00, malam = 22:00–06:00.
String _sesiDariJam(String jam) {
  final parts = jam.split(':');
  final h = int.tryParse(parts[0]) ?? 0;
  if (h >= 6 && h < 12) return 'pagi';
  if (h >= 12 && h < 18) return 'siang';
  if (h >= 18 && h < 22) return 'sore';
  return 'malam';
}

// ─────────────────────────────────────────────────────────────
// Screen utama
// ─────────────────────────────────────────────────────────────

class PenugasanOtomatisScreen extends StatefulWidget {
  const PenugasanOtomatisScreen({super.key});

  @override
  State<PenugasanOtomatisScreen> createState() => _PenugasanOtomatisScreenState();
}

class _PenugasanOtomatisScreenState extends State<PenugasanOtomatisScreen>
    with SingleTickerProviderStateMixin {
  final _areaService      = AreaService();
  final _petugasService   = PetugasService();
  final _penugasanService = PenugasanService();

  List<AreaModel>  _areas   = [];
  List<UserModel>  _petugas = [];
  bool   _isLoadingData = true;
  String? _loadError;

  DateTime _tanggalTugas = DateTime.now();

  // labelArea+sesi → petugas yang dipilih (key: "$labelArea|$sesiKey")
  final Map<String, UserModel?> _petugasPerLabel = {};

  late List<_SlotJadwal> _slots;
  final Set<int> _selectedIndices = {};

  bool _isSaving  = false;
  bool _sudahDiSubmit = false; // validasi merah hanya muncul setelah submit ditekan
  int  _berhasilDibuat = 0;
  int  _gagal     = 0;
  final List<String> _errorLog = [];

  late TabController _tabController;

  // ── helpers ──

  List<String> get _labelAreaUnik {
    final seen = <String>[];
    for (final s in _slots) {
      if (!seen.contains(s.labelArea)) seen.add(s.labelArea);
    }
    return seen;
  }

  Map<String, List<int>> get _indicesByLabel {
    final map = <String, List<int>>{};
    for (int i = 0; i < _slots.length; i++) {
      map.putIfAbsent(_slots[i].labelArea, () => []).add(i);
    }
    return map;
  }

  /// Kelompokkan index slot berdasarkan sesi
  Map<String, List<int>> get _indicesBySesi {
    final map = <String, List<int>>{};
    for (int i = 0; i < _slots.length; i++) {
      map.putIfAbsent(_slots[i].sesiKey, () => []).add(i);
    }
    return map;
  }

  /// Sesi yang punya slot, urut sesuai _sesiOrder
  List<String> get _sesiAktif {
    final keys = _indicesBySesi.keys.toList()
      ..sort((a, b) => _sesiOrder.indexOf(a).compareTo(_sesiOrder.indexOf(b)));
    return keys;
  }

  /// Slot dalam sesi terurut naik berdasarkan jamMulai
  List<int> _sortedIndicesSesi(String sesi) {
    final indices = _indicesBySesi[sesi] ?? [];
    final sorted = List<int>.from(indices)
      ..sort((a, b) =>
          _slots[a]._menitMulai.compareTo(_slots[b]._menitMulai));
    return sorted;
  }

  /// Jumlah slot terpilih pada sesi aktif saat ini
  int get _dipilihSesiAktif {
    if (_tabController.index < 0) return 0;
    final sesi = _sesiAktif.isEmpty
        ? null
        : _sesiAktif[_tabController.index.clamp(0, _sesiAktif.length - 1)];
    if (sesi == null) return 0;
    return (_indicesBySesi[sesi] ?? [])
        .where((i) => _selectedIndices.contains(i))
        .length;
  }

  bool get _bisaSubmit {
    if (_selectedIndices.isEmpty) return false;
    for (final i in _selectedIndices) {
      final slot = _slots[i];
      final key = '${slot.labelArea}|${slot.sesiKey}';
      if (_petugasPerLabel[key] == null) return false;
    }
    return true;
  }

  /// Jumlah slot terpilih yang belum punya petugas
  int get _slotTanpaPetugas {
    int count = 0;
    for (final i in _selectedIndices) {
      final slot = _slots[i];
      if (_petugasPerLabel['${slot.labelArea}|${slot.sesiKey}'] == null) count++;
    }
    return count;
  }

  // ── lifecycle ──

  @override
  void initState() {
    super.initState();
    _slots = _buildJadwalBaku();
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() { _isLoadingData = true; _loadError = null; });
    try {
      final results = await Future.wait([
        _areaService.getAll(),
        _petugasService.getAll(),
      ]);
      _areas   = (results[0] as List<AreaModel>)..retainWhere((a) => a.statusAktif);
      _petugas = (results[1] as List<UserModel>)..retainWhere((p) => p.statusAktif);

      for (final slot in _slots) {
        final key = slot.namaAreaKey.toLowerCase().trim();
        slot.area = _areas.firstWhereOrNull((a) => a.namaArea.toLowerCase().trim() == key);
        slot.area ??= _areas.firstWhereOrNull((a) => a.namaArea.toLowerCase().contains(key));
        slot.area ??= _areas.firstWhereOrNull((a) => key.contains(a.namaArea.toLowerCase().trim()));
        slot.idArea = slot.area?.id;
      }

      _selectedIndices.clear();
      for (int i = 0; i < _slots.length; i++) {
        if (_slots[i].idArea != null) _selectedIndices.add(i);
      }

      for (final slot in _slots) {
        final key = '${slot.labelArea}|${slot.sesiKey}';
        _petugasPerLabel.putIfAbsent(key, () => null);
      }

      final sesiList = _sesiAktif;
      _tabController = TabController(length: sesiList.length, vsync: this);
      _tabController.addListener(() {
        if (mounted) setState(() {}); // refresh label hitungan per-tab
      });
    } on ApiException catch (e) {
      _loadError = e.message;
    } catch (e) {
      _loadError = 'Error tidak terduga: $e';
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  // ── actions ──

  Future<void> _pickTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalTugas,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _tanggalTugas = picked);
  }

  Future<void> _editJamSlot(int idx) async {
    final slot = _slots[idx];
    final pMulai = slot.jamMulai.split(':');
    final pickedMulai = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(pMulai[0]), minute: int.parse(pMulai[1])),
      helpText: 'Jam Mulai – ${slot.labelArea}',
    );
    if (pickedMulai == null || !mounted) return;

    final pSelesai = slot.jamSelesai.split(':');
    final pickedSelesai = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(pSelesai[0]), minute: int.parse(pSelesai[1])),
      helpText: 'Jam Selesai – ${slot.labelArea}',
    );
    if (pickedSelesai == null || !mounted) return;

    setState(() {
      slot.jamMulai   = _fmt(pickedMulai);
      slot.jamSelesai = _fmt(pickedSelesai);
    });
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// Isi semua slot kosong pada sesi aktif dengan petugas terpilih.
  /// Mengisi setiap labelArea dalam sesi ini yang belum punya petugas
  /// (slot dengan area valid saja).
  void _isiSemuaSlotSesi(String sesi, UserModel? petugas) {
    if (petugas == null) return;
    final indices = _sortedIndicesSesi(sesi);
    setState(() {
      for (final i in indices) {
        final slot = _slots[i];
        if (slot.idArea == null) continue;
        final key = '${slot.labelArea}|$sesi';
        if (_petugasPerLabel[key] == null) {
          _petugasPerLabel[key] = petugas;
        }
      }
    });
  }

  /// Daftar petugas yang bisa dipilih untuk dropdown "isi semua":
  /// semua petugas aktif.
  List<UserModel> get _petugasAktif => _petugas;

  Future<void> _submit() async {
    setState(() => _sudahDiSubmit = true);
    if (!_bisaSubmit) {
      _showSnack('Pilih petugas untuk setiap area yang akan dijadwalkan.');
      return;
    }
    setState(() { _isSaving = true; _berhasilDibuat = 0; _gagal = 0; _errorLog.clear(); });

    final tanggalStr = DateFormat('yyyy-MM-dd').format(_tanggalTugas);

    for (final i in List<int>.from(_selectedIndices)) {
      final slot    = _slots[i];
      final petugas = _petugasPerLabel['${slot.labelArea}|${slot.sesiKey}'];
      if (petugas == null || slot.idArea == null) {
        _gagal++;
        _errorLog.add('${slot.labelArea} ${slot.jamMulai}: area atau petugas kosong');
        continue;
      }
      try {
        await _penugasanService.create(
          idPetugas: petugas.id,
          idArea: slot.idArea!,
          tanggalTugas: tanggalStr,
          jamMulaiRencana: slot.jamMulai,
          jamSelesaiRencana: slot.jamSelesai,
          instruksi: slot.instruksi,
        );
        _berhasilDibuat++;
      } on ApiException catch (e) {
        _gagal++;
        final detail = (e.errors != null && e.errors!.isNotEmpty)
            ? e.errors!.entries.map((en) {
                final msgs = en.value is List ? (en.value as List).join(', ') : en.value.toString();
                return '${en.key}: $msgs';
              }).join(' | ')
            : e.message;
        _errorLog.add('${slot.labelArea} ${slot.jamMulai}: $detail');
      } catch (e) {
        _gagal++;
        _errorLog.add('${slot.labelArea} ${slot.jamMulai}: $e');
      }
    }

    if (mounted) {
      setState(() => _isSaving = false);
      _showHasilDialog();
    }
  }

  void _showHasilDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              _gagal == 0 ? Icons.check_circle : Icons.warning_amber_rounded,
              color: _gagal == 0 ? Colors.green : Colors.orange,
            ),
            const SizedBox(width: 8),
            const Text('Hasil Jadwal'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ResultRow(ikon: Icons.check_circle, warna: Colors.green,
                  label: 'Berhasil', nilai: '$_berhasilDibuat penugasan'),
              if (_gagal > 0) ...[
                _ResultRow(ikon: Icons.cancel, warna: Colors.red,
                    label: 'Gagal', nilai: '$_gagal penugasan'),
                const SizedBox(height: 10),
                const Text('Detail kegagalan:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _errorLog
                        .map((e) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text('• $e', style: const TextStyle(fontSize: 11, color: Colors.red)),
                            ))
                        .toList(),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (_berhasilDibuat > 0) Navigator.pop(context, true);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: isError ? Colors.red : Colors.green),
    );
  }

  // ── build ──

  @override
  Widget build(BuildContext context) {
    final sesiAktif = _sesiAktif;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Penugasan Harian'),
        backgroundColor: _kBiruUtama,
        foregroundColor: Colors.white,
        bottom: _isLoadingData || _loadError != null || sesiAktif.isEmpty
            ? null
            : TabBar(
                controller: _tabController,
                isScrollable: true,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: Colors.white,
                tabAlignment: TabAlignment.start,
                // Label tab menampilkan jumlah slot per-sesi
                tabs: sesiAktif
                    .map((s) => Tab(
                        text: '${_sesiLabel[s] ?? s} (${(_indicesBySesi[s] ?? []).length})'))
                    .toList(),
              ),
      ),
      body: _isLoadingData
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? _ErrorView(message: _loadError!, onRetry: _loadData)
              : _buildBody(),
    );
  }

  Widget _buildBody() {
    final tanggalLabel = DateFormat('EEE, dd MMM yyyy', 'id').format(_tanggalTugas);
    final totalDipilih = _selectedIndices.length;
    final sesiAktif = _sesiAktif.isEmpty ? null : _sesiAktif[_tabController.index.clamp(0, _sesiAktif.length - 1)];

    // Area tidak cocok ke DB
    final areaTidakCocok = _labelAreaUnik
        .where((label) {
          final idxList = _indicesByLabel[label] ?? [];
          return idxList.isNotEmpty && _slots[idxList.first].idArea == null;
        })
        .toList();

    return Column(
      children: [
        // ── Header: tanggal + ringkasan sesi aktif ──
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _pickTanggal,
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 18, color: _kBiruUtama),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          tanggalLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: _kBiruUtama,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.edit, size: 13, color: _kBiruUtama),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _kBiruUtama.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  (sesiAktif != null && sesiAktif.isNotEmpty)
                      ? '$_dipilihSesiAktif dipilih (${_sesiLabel[sesiAktif] ?? sesiAktif})'
                      : '$totalDipilih slot dipilih',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _kBiruUtama,
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── Warning area tidak cocok ──
        if (areaTidakCocok.isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 0),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _kAmberIgd.withValues(alpha: 0.1),
              border: Border(bottom: BorderSide(color: _kAmberIgd.withValues(alpha: 0.3))),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: _kAmberIgd, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Area tidak ditemukan di DB: ${areaTidakCocok.join(', ')}',
                    style: const TextStyle(fontSize: 11, color: _kAmberIgd),
                  ),
                ),
              ],
            ),
          ),

        const Divider(height: 1),

        // ── Konten tab ──
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: _sesiAktif.map((sesi) => _buildSesiTab(sesi)).toList(),
          ),
        ),

        // ── Footer tombol buat + penjelasan ──
        SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, -2)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.icon(
                  onPressed: (_bisaSubmit && !_isSaving) ? _submit : null,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.playlist_add_check),
                  label: Text(
                    _isSaving
                        ? 'Membuat penugasan...'
                        : 'Buat $totalDipilih Penugasan',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _kBiruUtama,
                    disabledBackgroundColor: Colors.grey.withValues(alpha: 0.3),
                    minimumSize: const Size(double.infinity, 46),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isSaving
                      ? 'Mohon tunggu, sedang membuat penugasan...'
                      : _bisaSubmit
                          ? 'Semua slot terpilih sudah memiliki petugas.'
                          : (_slotTanpaPetugas > 0
                              ? '$_slotTanpaPetugas slot belum ada petugas'
                              : (_selectedIndices.isEmpty
                                  ? 'Belum ada slot yang dipilih.'
                                  : 'Lengkapi pilihan petugas terlebih dahulu.')),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: _bisaSubmit ? Colors.green : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSesiTab(String sesi) {
    // Slot sesi ini, terurut jamMulai naik
    final indicesSesi = _sortedIndicesSesi(sesi);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      children: [
        // ── Dropdown "isi semua slot sesi ini" ──
        _buildIsiSemuaWidget(sesi),

        const SizedBox(height: 8),

        // ── Baris slot compact ──
        ...indicesSesi.map((idx) => _buildSlotRow(sesi, idx)),
      ],
    );
  }

  /// Dropdown untuk mengisi semua slot terpilih yang masih kosong di sesi ini.
  Widget _buildIsiSemuaWidget(String sesi) {
    final slotKosong = _sortedIndicesSesi(sesi)
        .where((i) => _slots[i].idArea != null && _selectedIndices.contains(i))
        .where((i) => _petugasPerLabel['${_slots[i].labelArea}|$sesi'] == null)
        .length;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: _kBiruUtama.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBiruUtama.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flash_on, size: 16, color: _kBiruUtama),
              const SizedBox(width: 6),
              Text(
                'Isi semua slot sesi ini dengan:',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _kBiruUtama,
                ),
              ),
              const Spacer(),
              Text(
                '$slotKosong slot kosong',
                style: TextStyle(
                  fontSize: 11,
                  color: slotKosong > 0 ? _kBiruUtama : Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<UserModel>(
            value: null, // selalu kosong; aksi, bukan state
            isDense: true,
            decoration: const InputDecoration(
              hintText: 'Pilih petugas…',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              prefixIcon: Icon(Icons.person_add_alt_1, size: 18),
            ),
            items: _petugasAktif
                .map((p) => DropdownMenuItem(
                      value: p,
                      child: Text(p.namaLengkap,
                          style: const TextStyle(fontSize: 13)),
                    ))
                .toList(),
            onChanged: (p) => _isiSemuaSlotSesi(sesi, p),
          ),
        ],
      ),
    );
  }

  /// Baris slot compact: [Checkbox] [Area + time chip] [Petugas dropdown]
  Widget _buildSlotRow(String sesi, int idx) {
    final slot = _slots[idx];
    final isChecked = _selectedIndices.contains(idx);
    final areaValid = slot.idArea != null;
    final key = '${slot.labelArea}|$sesi';
    final selectedPetugas = _petugasPerLabel[key];
    final showError = _sudahDiSubmit && isChecked && selectedPetugas == null && areaValid;

    // IGD diberi identitas amber agar tidak bentrok dengan merah error.
    final isIgd = slot.labelArea == 'IGD';
    final chipColor = isIgd ? _kAmberIgd : _kBiruUtama;

    return Container(
      height: 56,
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: !areaValid
              ? Colors.grey.withValues(alpha: 0.4)
              : (showError ? Colors.red : _kBiruUtama.withValues(alpha: 0.15)),
          width: showError ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          // ── Checkbox ──
          SizedBox(
            width: 38,
            child: Checkbox(
              value: isChecked,
              activeColor: _kBiruUtama,
              visualDensity: VisualDensity.compact,
              onChanged: areaValid
                  ? (_) => setState(() {
                        if (_selectedIndices.contains(idx)) {
                          _selectedIndices.remove(idx);
                        } else {
                          _selectedIndices.add(idx);
                        }
                      })
                  : null,
            ),
          ),

          // ── Area + time chip ──
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        slot.labelArea,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: areaValid
                              ? (isIgd ? _kAmberIgd : Colors.black87)
                              : Colors.grey,
                        ),
                      ),
                    ),
                    if (!areaValid) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.warning_amber_rounded,
                          size: 13, color: _kAmberIgd),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                // Time chip — tap untuk edit jam
                _JamChip(
                  slot: slot,
                  isActive: isChecked && areaValid,
                  color: chipColor,
                  onTap: (areaValid && isChecked) ? () => _editJamSlot(idx) : null,
                ),
              ],
            ),
          ),

          // ── Petugas dropdown ──
          SizedBox(
            width: 150,
            child: areaValid
                ? DropdownButtonHideUnderline(
                    child: DropdownButton2Styleless(
                      value: selectedPetugas,
                      hint: 'Pilih…',
                      showError: showError,
                      items: _opsiPetugas(sesi, slot.labelArea, selectedPetugas),
                      onChanged: (p) =>
                          setState(() => _petugasPerLabel[key] = p),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'N/A',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// Opsi petugas untuk slot; petugas yang sudah dipakai area lain
  /// pada sesi yang sama dikecualikan.
  List<DropdownMenuItem<UserModel>> _opsiPetugas(
      String sesi, String labelArea, UserModel? selected) {
    // Kumpulkan petugas yang sudah dipakai label lain di sesi ini
    final terpakaiLain = <int>{};
    for (final e in _petugasPerLabel.entries) {
      final parts = e.key.split('|');
      if (parts.length != 2) continue;
      if (parts[1] != sesi) continue;
      if (parts[0] == labelArea) continue;
      final p = e.value;
      if (p != null) terpakaiLain.add(p.id);
    }

    return _petugas
        .where((p) => !terpakaiLain.contains(p.id) || p.id == selected?.id)
        .map((p) => DropdownMenuItem(
              value: p,
              child: Text(p.namaLengkap,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12)),
            ))
        .toList();
  }
}

// ─────────────────────────────────────────────────────────────
// DropdownButton tanpa garis bawah, dengan border sesuai error state
// ─────────────────────────────────────────────────────────────

class DropdownButton2Styleless extends StatelessWidget {
  final UserModel? value;
  final String hint;
  final bool showError;
  final List<DropdownMenuItem<UserModel>> items;
  final ValueChanged<UserModel?> onChanged;

  const DropdownButton2Styleless({
    super.key,
    required this.value,
    required this.hint,
    required this.showError,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: showError
              ? Colors.red
              : (value != null
                  ? _kBiruUtama.withValues(alpha: 0.4)
                  : Colors.grey.withValues(alpha: 0.3)),
          width: showError ? 1.5 : 1,
        ),
        color: showError ? Colors.red.withValues(alpha: 0.04) : null,
      ),
      child: DropdownButton<UserModel>(
        value: value,
        isExpanded: true,
        isDense: true,
        underline: const SizedBox.shrink(),
        borderRadius: BorderRadius.circular(8),
        hint: Text(hint,
            style: TextStyle(
                fontSize: 12,
                color: showError ? Colors.red : Colors.grey)),
        items: items,
        onChanged: onChanged,
        icon: const Icon(Icons.arrow_drop_down, size: 18),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Chip jam
// ─────────────────────────────────────────────────────────────

class _JamChip extends StatelessWidget {
  final _SlotJadwal slot;
  final bool isActive;
  final Color color;
  final VoidCallback? onTap;

  const _JamChip({
    required this.slot,
    required this.isActive,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: isActive ? color.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isActive ? color.withValues(alpha: 0.4) : Colors.grey.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.access_time, size: 10, color: isActive ? color : Colors.grey),
            const SizedBox(width: 3),
            Text(
              '${slot.jamMulai}–${slot.jamSelesai}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isActive ? color : Colors.grey,
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 2),
              Icon(Icons.edit, size: 8, color: color.withValues(alpha: 0.6)),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Widget pembantu
// ─────────────────────────────────────────────────────────────

class _ResultRow extends StatelessWidget {
  final IconData ikon;
  final Color warna;
  final String label;
  final String nilai;

  const _ResultRow({required this.ikon, required this.warna, required this.label, required this.nilai});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(ikon, color: warna, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          Text(nilai, style: TextStyle(fontWeight: FontWeight.bold, color: warna)),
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
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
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

// ─────────────────────────────────────────────────────────────
// Extension helper
// ─────────────────────────────────────────────────────────────

extension _ListX<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final e in this) {
      if (test(e)) return e;
    }
    return null;
  }
}
