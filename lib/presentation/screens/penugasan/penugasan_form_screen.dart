import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/area_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/area_service.dart';
import '../../../data/services/penugasan_service.dart';
import '../../../data/services/petugas_service.dart';

// ─────────────────────────────────────────────────────────────
// Definisi sesi — satu warna, konsisten dengan layar lain
// ─────────────────────────────────────────────────────────────

class _Sesi {
  final String key;
  final String label;
  final String jamMulai;
  final String jamSelesai;

  const _Sesi({
    required this.key,
    required this.label,
    required this.jamMulai,
    required this.jamSelesai,
  });
}

const List<_Sesi> _daftarSesi = [
  _Sesi(key: 'pagi',  label: 'Pagi',  jamMulai: '06:00', jamSelesai: '12:00'),
  _Sesi(key: 'siang', label: 'Siang', jamMulai: '12:00', jamSelesai: '18:00'),
  _Sesi(key: 'sore',  label: 'Sore',  jamMulai: '18:00', jamSelesai: '22:00'),
  _Sesi(key: 'malam', label: 'Malam', jamMulai: '22:00', jamSelesai: '06:00'),
];

const _kBiru = Color(0xFF1565C0);

// ─────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────

class PenugasanFormScreen extends StatefulWidget {
  const PenugasanFormScreen({super.key});

  @override
  State<PenugasanFormScreen> createState() => _PenugasanFormScreenState();
}

class _PenugasanFormScreenState extends State<PenugasanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _instruksiController = TextEditingController();

  final _areaService = AreaService();
  final _petugasService = PetugasService();
  final _penugasanService = PenugasanService();

  List<AreaModel> _areas = [];
  List<UserModel> _petugas = [];
  bool _isLoadingData = true;
  bool _isSaving = false;
  String? _loadError;

  AreaModel? _selectedArea;
  // Default hari ini — hemat satu langkah
  DateTime _tanggalTugas = DateTime.now();

  /// Petugas per sesi — null = tidak diisi (tidak dibuat)
  final Map<String, UserModel?> _petugasPerSesi = {
    'pagi': null,
    'siang': null,
    'sore': null,
    'malam': null,
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _instruksiController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoadingData = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        _areaService.getAll(),
        _petugasService.getAll(),
      ]);
      _areas = (results[0] as List).cast<AreaModel>()
        ..retainWhere((a) => a.statusAktif);
      _petugas = (results[1] as List).cast<UserModel>()
        ..retainWhere((p) => p.statusAktif);
    } on ApiException catch (e) {
      _loadError = e.message;
    } catch (e) {
      _loadError = 'Error tidak terduga: $e';
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  Future<void> _pickTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalTugas,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _tanggalTugas = picked);
  }

  bool get _adaSesiTerisi =>
      _petugasPerSesi.values.any((p) => p != null);

  int get _jumlahSesiTerisi =>
      _petugasPerSesi.values.where((p) => p != null).length;

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_adaSesiTerisi) {
      _showSnack('Pilih minimal satu petugas untuk sesi.');
      return;
    }

    setState(() => _isSaving = true);

    final tanggalStr = DateFormat('yyyy-MM-dd').format(_tanggalTugas);
    final sesiToCreate =
        _daftarSesi.where((s) => _petugasPerSesi[s.key] != null).toList();

    int berhasil = 0;
    final List<String> gagal = [];

    for (final sesi in sesiToCreate) {
      final petugas = _petugasPerSesi[sesi.key]!;
      try {
        await _penugasanService.create(
          idPetugas: petugas.id,
          idArea: _selectedArea!.id,
          tanggalTugas: tanggalStr,
          jamMulaiRencana: sesi.jamMulai,
          jamSelesaiRencana: sesi.jamSelesai,
          instruksi: _instruksiController.text.trim().isEmpty
              ? null
              : _instruksiController.text.trim(),
        );
        berhasil++;
      } on ApiException catch (e) {
        gagal.add('Sesi ${sesi.label}: ${e.message}');
      }
    }

    if (mounted) {
      setState(() => _isSaving = false);
      if (gagal.isEmpty) {
        _showSnack('$berhasil penugasan berhasil dibuat.', isError: false);
        Navigator.pop(context, true);
      } else {
        _showSnack(
            '$berhasil berhasil, ${gagal.length} gagal:\n${gagal.join('\n')}');
        if (berhasil > 0) Navigator.pop(context, true);
      }
    }
  }

  void _showSnack(String msg, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Penugasan'),
        backgroundColor: _kBiru,
        foregroundColor: Colors.white,
      ),
      body: _isLoadingData
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            color: Colors.red, size: 48),
                        const SizedBox(height: 12),
                        Text('Gagal memuat data:\n$_loadError',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadData,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    // ── Form scrollable ──
                    Expanded(
                      child: Form(
                        key: _formKey,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          children: [
                            // ── Area ──
                            DropdownButtonFormField<AreaModel>(
                              value: _selectedArea,
                              decoration: const InputDecoration(
                                labelText: 'Area / Ruangan',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.location_on_outlined),
                              ),
                              items: _areas
                                  .map((a) => DropdownMenuItem(
                                        value: a,
                                        child: Text(a.namaArea),
                                      ))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _selectedArea = v),
                              validator: (v) =>
                                  v == null ? 'Pilih area terlebih dahulu' : null,
                            ),
                            const SizedBox(height: 12),

                            // ── Tanggal — tap untuk ubah, default hari ini ──
                            InkWell(
                              onTap: _pickTanggal,
                              borderRadius: BorderRadius.circular(4),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Tanggal Tugas',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.calendar_today),
                                  suffixIcon: Icon(Icons.edit,
                                      size: 16, color: _kBiru),
                                ),
                                child: Text(
                                  DateFormat('EEEE, dd MMMM yyyy', 'id')
                                      .format(_tanggalTugas),
                                  style: const TextStyle(
                                      fontSize: 14, color: Colors.black87),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // ── Judul sesi ──
                            Row(
                              children: [
                                const Text(
                                  'Petugas per Sesi',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: _kBiru,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  'Kosong = tidak dibuat',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade500),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // ── Baris sesi — compact ──
                            ..._daftarSesi.map((sesi) => _buildSesiRow(sesi)),

                            const SizedBox(height: 16),

                            // ── Instruksi ──
                            TextFormField(
                              controller: _instruksiController,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Instruksi (opsional)',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.notes_outlined),
                                alignLabelWithHint: true,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),

                    // ── Tombol sticky di bawah ──
                    SafeArea(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, -2),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FilledButton(
                              onPressed:
                                  (_adaSesiTerisi && !_isSaving) ? _simpan : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: _kBiru,
                                disabledBackgroundColor:
                                    Colors.grey.withValues(alpha: 0.3),
                                minimumSize:
                                    const Size(double.infinity, 46),
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white),
                                    )
                                  : Text(
                                      _adaSesiTerisi
                                          ? 'Buat $_jumlahSesiTerisi Penugasan'
                                          : 'Buat Penugasan',
                                      style: const TextStyle(fontSize: 15),
                                    ),
                            ),
                            if (!_adaSesiTerisi) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Pilih minimal satu petugas untuk membuat penugasan',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade500),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  /// Satu baris sesi: nama sesi + jam | dropdown petugas
  Widget _buildSesiRow(_Sesi sesi) {
    final petugasTerpilih = _petugasPerSesi[sesi.key];

    // Petugas yang sudah dipakai sesi lain dikecualikan
    final idSudahDipakai = _petugasPerSesi.entries
        .where((e) => e.key != sesi.key && e.value != null)
        .map((e) => e.value!.id)
        .toSet();
    final petugasTersedia =
        _petugas.where((p) => !idSudahDipakai.contains(p.id)).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: petugasTerpilih != null
              ? _kBiru.withValues(alpha: 0.4)
              : Colors.grey.shade300,
        ),
      ),
      child: Row(
        children: [
          // Label sesi + jam
          SizedBox(
            width: 110,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sesi ${sesi.label}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${sesi.jamMulai}–${sesi.jamSelesai}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Dropdown petugas
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<UserModel?>(
                value: petugasTerpilih,
                isDense: true,
                isExpanded: true,
                hint: const Text(
                  'Pilih petugas',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                items: [
                  const DropdownMenuItem<UserModel?>(
                    value: null,
                    child: Text(
                      'Tidak ada',
                      style: TextStyle(fontSize: 13, color: Colors.black45),
                    ),
                  ),
                  ...petugasTersedia.map((p) => DropdownMenuItem<UserModel?>(
                        value: p,
                        child: Text(p.namaLengkap,
                            style: const TextStyle(fontSize: 13)),
                      )),
                ],
                onChanged: (v) =>
                    setState(() => _petugasPerSesi[sesi.key] = v),
              ),
            ),
          ),

          // Indikator terisi
          if (petugasTerpilih != null)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Icon(Icons.check_circle, color: Colors.green, size: 16),
            ),
        ],
      ),
    );
  }
}
