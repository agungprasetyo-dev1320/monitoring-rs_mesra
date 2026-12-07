import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/laporan_area_kotor_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/laporan_area_kotor_service.dart';
import '../../../data/services/petugas_service.dart';
import '../../../providers/auth_provider.dart';

class LaporanAreaKotorDetailScreen extends StatefulWidget {
  final int laporanId;

  const LaporanAreaKotorDetailScreen({super.key, required this.laporanId});

  @override
  State<LaporanAreaKotorDetailScreen> createState() =>
      _LaporanAreaKotorDetailScreenState();
}

class _LaporanAreaKotorDetailScreenState
    extends State<LaporanAreaKotorDetailScreen> {
  final _service = LaporanAreaKotorService();
  final _petugasService = PetugasService();
  final _picker = ImagePicker();
  
  LaporanAreaKotorModel? _laporan;
  List<UserModel> _petugasList = [];
  bool _isLoading = true;
  bool _isLoadingPetugas = false;
  String? _error;
  bool _isUpdating = false;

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
      _laporan = await _service.getById(widget.laporanId);
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadPetugas() async {
    if (_isLoadingPetugas) return;
    setState(() => _isLoadingPetugas = true);
    try {
      final all = await _petugasService.getAll();
      _petugasList = all.where((p) => p.statusAktif).toList();
    } catch (_) {}
    if (mounted) setState(() => _isLoadingPetugas = false);
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => _isUpdating = true);
    try {
      _laporan = await _service.updateStatus(
          id: widget.laporanId, statusTindakLanjut: newStatus);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status diperbarui ke: $newStatus'),
          backgroundColor: Colors.green,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _assignPetugas() async {
    if (_petugasList.isEmpty) await _loadPetugas();

    if (!mounted) return;
    final selected = await showDialog<UserModel>(
      context: context,
      builder: (ctx) => _PetugasPickerDialog(petugasList: _petugasList),
    );
    if (selected == null) return;

    setState(() => _isUpdating = true);
    try {
      _laporan = await _service.assignPetugas(
        id: widget.laporanId,
        idPetugasDitugaskan: selected.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${selected.namaLengkap} ditugaskan!'),
          backgroundColor: Colors.green,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _kirimFotoBersih() async {
    final picked =
        await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    if (picked == null) return;

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kirim Foto Hasil Bersih?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Area sudah dibersihkan?'),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(picked.path),
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    if (konfirmasi != true) return;

    setState(() => _isUpdating = true);
    try {
      _laporan = await _service.kirimFotoBersih(
        id: widget.laporanId,
        fotoBersih: File(picked.path),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto hasil bersih berhasil dikirim!'),
          backgroundColor: Colors.green,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isSupervisor = auth.isSupervisor;
    final isPetugas = auth.isPetugas;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Area Kotor'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _laporan == null
                  ? const Center(child: Text('Data tidak ditemukan.'))
                  : _buildBody(isSupervisor, isPetugas, auth.currentUser!.id),
    );
  }

  Widget _buildBody(bool isSupervisor, bool isPetugas, int userId) {
    final l = _laporan!;
    final waktu =
        DateFormat('dd MMM yyyy, HH:mm', 'id').format(l.waktuLapor.toLocal());

    // Petugas yang ditugaskan bisa kirim foto bersih
    final bisaKirimFoto =
        isPetugas && l.idPetugasDitugaskan == userId && l.perluFotoBersih;

    // Supervisor bisa assign jika belum ada petugas
    final bisaAssign = isSupervisor &&
        l.idPetugasDitugaskan == null &&
        l.statusTindakLanjut != 'selesai';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Foto kotor ──
        if (l.fotoUrl != null && l.fotoUrl!.isNotEmpty) ...[
          const Text('Foto Kondisi Kotor',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: l.fotoUrl!,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Container(
                height: 220,
                color: Colors.grey[200],
                child: const Icon(Icons.broken_image, size: 48),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // ── Foto bersih (jika sudah ada) ──
        if (l.sudahAdaFotoBersih &&
            l.fotoBersihUrl != null &&
            l.fotoBersihUrl!.isNotEmpty) ...[
          Row(
            children: [
              const Text('Foto Hasil Bersih',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const Spacer(),
              if (l.waktuFotoBersih != null)
                Text(
                  DateFormat('dd MMM, HH:mm', 'id')
                      .format(l.waktuFotoBersih!.toLocal()),
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: l.fotoBersihUrl!,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Container(
                height: 220,
                color: Colors.grey[200],
                child: const Icon(Icons.broken_image, size: 48),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // ── Info utama ──
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row('Area', l.area?.namaArea ?? '-'),
                if (l.area?.lokasi != null) _row('Lokasi', l.area!.lokasi!),
                _row('Pelapor', l.pelapor?.namaLengkap ?? '-'),
                _row('Peran Pelapor',
                    l.dariSupervisor ? 'Supervisor' : 'Petugas'),
                _row('Waktu Lapor', waktu),
                _row('Prioritas', l.prioritas.toUpperCase(),
                    color: _prioritasColor(l.prioritas)),
                _row('Status', l.statusTindakLanjut,
                    color: _statusColor(l.statusTindakLanjut)),
                if (l.petugasDitugaskan != null)
                  _row('Petugas Ditugaskan', l.petugasDitugaskan!.namaLengkap),
                const Divider(height: 20),
                const Text('Deskripsi Kondisi',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.black54)),
                const SizedBox(height: 4),
                Text(l.deskripsiKondisi),
                if (l.catatanTindakLanjut != null) ...[
                  const Divider(height: 20),
                  const Text('Catatan Tindak Lanjut',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.black54)),
                  const SizedBox(height: 4),
                  Text(l.catatanTindakLanjut!),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // ── Tombol aksi — supervisor ──
        if (isSupervisor) ...[
          if (bisaAssign)
            FilledButton.icon(
              onPressed: _isUpdating ? null : _assignPetugas,
              icon: const Icon(Icons.person_add),
              label: const Text('Tugaskan Petugas'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          if (l.statusTindakLanjut == 'baru' && !bisaAssign)
            FilledButton.icon(
              onPressed: _isUpdating ? null : () => _updateStatus('diproses'),
              icon: const Icon(Icons.autorenew),
              label: const Text('Tandai Diproses'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.blue,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          if (l.statusTindakLanjut == 'diproses')
            FilledButton.icon(
              onPressed: _isUpdating ? null : () => _updateStatus('selesai'),
              icon: const Icon(Icons.check_circle),
              label: const Text('Selesaikan'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          if (_isUpdating) const LinearProgressIndicator(),
        ],

        // ── Tombol aksi — petugas ──
        if (bisaKirimFoto) ...[
          FilledButton.icon(
            onPressed: _isUpdating ? null : _kirimFotoBersih,
            icon: const Icon(Icons.camera_alt),
            label: const Text('Kirim Foto Hasil Bersih'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.green,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          if (_isUpdating) const LinearProgressIndicator(),
        ],
      ],
    );
  }

  Widget _row(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(label,
                style: const TextStyle(color: Colors.black54, fontSize: 13)),
          ),
          Expanded(
            child: color != null
                ? Chip(
                    label: Text(value,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12)),
                    backgroundColor: color,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.zero,
                  )
                : Text(value,
                    style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Color _prioritasColor(String p) => switch (p) {
        'tinggi' => Colors.red,
        'normal' => Colors.orange,
        'rendah' => Colors.green,
        _ => Colors.grey,
      };

  Color _statusColor(String s) => switch (s) {
        'baru' => Colors.red,
        'diproses' => Colors.orange,
        'selesai' => Colors.green,
        _ => Colors.grey,
      };
}

// ─────────────────────────────────────────────────────────────
// Dialog pilih petugas
// ─────────────────────────────────────────────────────────────

class _PetugasPickerDialog extends StatelessWidget {
  final List<UserModel> petugasList;

  const _PetugasPickerDialog({required this.petugasList});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pilih Petugas'),
      content: SizedBox(
        width: double.maxFinite,
        child: petugasList.isEmpty
            ? const Text('Tidak ada petugas aktif.')
            : ListView.builder(
                shrinkWrap: true,
                itemCount: petugasList.length,
                itemBuilder: (_, i) {
                  final p = petugasList[i];
                  return ListTile(
                    leading: CircleAvatar(
                      child: Text(p.namaLengkap[0].toUpperCase()),
                    ),
                    title: Text(p.namaLengkap),
                    subtitle: Text(p.email, style: const TextStyle(fontSize: 12)),
                    onTap: () => Navigator.pop(context, p),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    );
  }
}
