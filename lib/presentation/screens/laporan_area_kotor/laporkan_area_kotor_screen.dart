import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/area_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/area_service.dart';
import '../../../data/services/laporan_area_kotor_service.dart';
import '../../../data/services/petugas_service.dart';
import '../../../providers/auth_provider.dart';

const _kBiru = Color(0xFF1565C0);

// Kategori masalah cepat
const _kategoriMasalah = [
  'Tumpahan cairan',
  'Sampah menumpuk',
  'Bau tidak sedap',
  'Toilet kotor',
  'Lantai licin',
  'Lainnya',
];

// Prioritas dengan label dan keterangan
class _PrioritasItem {
  final String key;
  final String label;
  final String keterangan;
  final Color warna;

  const _PrioritasItem({
    required this.key,
    required this.label,
    required this.keterangan,
    required this.warna,
  });
}

const _prioritasList = [
  _PrioritasItem(
    key: 'rendah',
    label: 'Rendah',
    keterangan: 'Bisa ditangani nanti',
    warna: Colors.green,
  ),
  _PrioritasItem(
    key: 'normal',
    label: 'Normal',
    keterangan: 'Tangani dalam 1–2 jam',
    warna: Color(0xFF1565C0),
  ),
  _PrioritasItem(
    key: 'tinggi',
    label: 'Tinggi',
    keterangan: 'Tangani segera (<30 menit)',
    warna: Colors.orange,
  ),
  _PrioritasItem(
    key: 'darurat',
    label: 'Darurat',
    keterangan: 'Berbahaya, tangani sekarang',
    warna: Colors.red,
  ),
];

class LaporkanAreaKotorScreen extends StatefulWidget {
  /// Jika area sudah diketahui (dari scan QR), langsung diisi
  final AreaModel? areaAwal;

  const LaporkanAreaKotorScreen({super.key, this.areaAwal});

  @override
  State<LaporkanAreaKotorScreen> createState() =>
      _LaporkanAreaKotorScreenState();
}

class _LaporkanAreaKotorScreenState extends State<LaporkanAreaKotorScreen> {
  final _service = LaporanAreaKotorService();
  final _areaService = AreaService();
  final _petugasService = PetugasService();
  final _catatanController = TextEditingController();
  final _picker = ImagePicker();

  List<AreaModel> _areaList = [];
  List<UserModel> _petugasList = [];
  AreaModel? _selectedArea;
  UserModel? _selectedPetugas;
  File? _selectedPhoto;
  String _selectedPrioritas = 'normal';
  String? _selectedKategori;
  bool _isLoading = false;
  bool _isLoadingData = true;
  bool _sudahCoba = false; // validasi hanya muncul setelah kirim ditekan

  @override
  void initState() {
    super.initState();
    _selectedArea = widget.areaAwal;
    _loadData();
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoadingData = true);
    try {
      final isSupervisor = context.read<AuthProvider>().isSupervisor;
      final results = await Future.wait([
        _areaService.getAktif(),
        if (isSupervisor) _petugasService.getAll(),
      ]);
      _areaList = results[0] as List<AreaModel>;
      if (isSupervisor && results.length > 1) {
        _petugasList = (results[1] as List<UserModel>)
          ..retainWhere((p) => p.statusAktif);
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoadingData = false);
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 80);
    if (picked != null) {
      setState(() => _selectedPhoto = File(picked.path));
    }
  }

  bool get _bisaKirim =>
      _selectedArea != null &&
      _selectedKategori != null &&
      _selectedPhoto != null;

  String get _alasanTidakBisaKirim {
    final kurang = <String>[];
    if (_selectedArea == null) kurang.add('area');
    if (_selectedKategori == null) kurang.add('kategori');
    if (_selectedPhoto == null) kurang.add('foto');
    return 'Lengkapi: ${kurang.join(', ')}';
  }

  Future<void> _submit() async {
    setState(() => _sudahCoba = true);
    if (!_bisaKirim) return;

    final deskripsi = _selectedKategori == 'Lainnya' &&
            _catatanController.text.trim().isNotEmpty
        ? _catatanController.text.trim()
        : _selectedKategori!;

    setState(() => _isLoading = true);
    try {
      await _service.laporkan(
        idArea: _selectedArea!.id,
        deskripsiKondisi: deskripsi,
        foto: _selectedPhoto!,
        prioritas: _selectedPrioritas,
        idPetugasDitugaskan: _selectedPetugas?.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_selectedPetugas != null
              ? 'Laporan dikirim & ${_selectedPetugas!.namaLengkap} ditugaskan!'
              : 'Laporan berhasil dikirim!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSupervisor = context.watch<AuthProvider>().isSupervisor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporkan Area Kotor'),
        backgroundColor: _kBiru,
        foregroundColor: Colors.white,
      ),
      body: _isLoadingData
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    children: [
                      // ── 1. Area * ──
                      _buildSectionLabel('Area', wajib: true),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<AreaModel>(
                        value: _selectedArea,
                        hint: const Text('Pilih area'),
                        decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          prefixIcon:
                              const Icon(Icons.location_on_outlined),
                          errorText: _sudahCoba && _selectedArea == null
                              ? 'Pilih area terlebih dahulu'
                              : null,
                          isDense: true,
                        ),
                        items: _areaList
                            .map((a) => DropdownMenuItem<AreaModel>(
                                value: a, child: Text(a.namaArea)))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedArea = v),
                      ),
                      const SizedBox(height: 16),

                      // ── 2. Foto * — paling menonjol ──
                      _buildSectionLabel('Foto', wajib: true),
                      const SizedBox(height: 6),
                      _buildFotoSection(),
                      const SizedBox(height: 16),

                      // ── 3. Kategori masalah * ──
                      _buildSectionLabel('Jenis Masalah', wajib: true),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _kategoriMasalah.map((k) {
                          final isSelected = _selectedKategori == k;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedKategori = k),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? _kBiru
                                    : _kBiru.withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? _kBiru
                                      : _kBiru.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                k,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : _kBiru,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      if (_sudahCoba && _selectedKategori == null) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Pilih jenis masalah',
                          style:
                              TextStyle(fontSize: 12, color: Colors.red),
                        ),
                      ],
                      // Catatan tambahan jika "Lainnya"
                      if (_selectedKategori == 'Lainnya') ...[
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _catatanController,
                          maxLines: 2,
                          maxLength: 200,
                          decoration: const InputDecoration(
                            hintText:
                                'Jelaskan kondisi area (opsional)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // ── 4. Prioritas — segmented button ──
                      _buildSectionLabel('Prioritas', wajib: false),
                      const SizedBox(height: 6),
                      _buildPrioritasSelector(),
                      const SizedBox(height: 16),

                      // ── 5. Tugaskan petugas — supervisor only ──
                      if (isSupervisor) ...[
                        _buildSectionLabel('Tugaskan Petugas',
                            wajib: false),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<UserModel?>(
                          value: _selectedPetugas,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            prefixIcon:
                                Icon(Icons.person_add_outlined),
                            isDense: true,
                          ),
                          items: [
                            const DropdownMenuItem<UserModel?>(
                              value: null,
                              child: Text(
                                'Tidak ditugaskan',
                                style: TextStyle(color: Colors.black54),
                              ),
                            ),
                            ..._petugasList.map((p) =>
                                DropdownMenuItem<UserModel?>(
                                  value: p,
                                  child: Text(p.namaLengkap),
                                )),
                          ],
                          onChanged: (v) =>
                              setState(() => _selectedPetugas = v),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Jika diisi, petugas langsung ditugaskan untuk membersihkan.',
                          style:
                              TextStyle(fontSize: 11, color: Colors.black45),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),

                // ── Tombol kirim sticky ──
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
                              (_bisaKirim && !_isLoading) ? _submit : () {
                                setState(() => _sudahCoba = true);
                              },
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                _bisaKirim ? _kBiru : Colors.grey.shade400,
                            minimumSize: const Size(double.infinity, 46),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white),
                                )
                              : const Text(
                                  'Kirim Laporan',
                                  style: TextStyle(fontSize: 15),
                                ),
                        ),
                        if (!_bisaKirim) ...[
                          const SizedBox(height: 4),
                          Text(
                            _alasanTidakBisaKirim,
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

  Widget _buildSectionLabel(String label, {required bool wajib}) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        if (wajib) ...[
          const SizedBox(width: 3),
          const Text('*',
              style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
        ],
      ],
    );
  }

  Widget _buildFotoSection() {
    if (_selectedPhoto != null) {
      return Stack(
        children: [
          GestureDetector(
            onTap: () => _showFotoOptions(),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                _selectedPhoto!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: GestureDetector(
              onTap: () => setState(() => _selectedPhoto = null),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(4),
                child: const Icon(Icons.close,
                    color: Colors.white, size: 18),
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: GestureDetector(
              onTap: () => _showFotoOptions(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit, color: Colors.white, size: 13),
                    SizedBox(width: 4),
                    Text('Ganti',
                        style: TextStyle(
                            color: Colors.white, fontSize: 11)),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Belum ada foto — tampilkan dua tombol besar
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickPhoto(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Kamera'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kBiru,
                  side: BorderSide(
                    color: _sudahCoba
                        ? Colors.red
                        : _kBiru.withValues(alpha: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickPhoto(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galeri'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kBiru,
                  side: BorderSide(
                    color: _sudahCoba
                        ? Colors.red
                        : _kBiru.withValues(alpha: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ],
        ),
        if (_sudahCoba && _selectedPhoto == null) ...[
          const SizedBox(height: 4),
          const Text(
            'Foto wajib ditambahkan',
            style: TextStyle(fontSize: 12, color: Colors.red),
          ),
        ],
      ],
    );
  }

  void _showFotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrioritasSelector() {
    final selected = _prioritasList
        .firstWhere((p) => p.key == _selectedPrioritas);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: _prioritasList.map((p) {
            final isSelected = _selectedPrioritas == p.key;
            return Expanded(
              child: GestureDetector(
                onTap: () =>
                    setState(() => _selectedPrioritas = p.key),
                child: Container(
                  margin: EdgeInsets.only(
                      right:
                          p.key == _prioritasList.last.key ? 0 : 6),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? p.warna
                        : p.warna.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? p.warna
                          : p.warna.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    p.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : p.warna,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 4),
        Text(
          selected.keterangan,
          style: TextStyle(
              fontSize: 11, color: selected.warna),
        ),
      ],
    );
  }
}
