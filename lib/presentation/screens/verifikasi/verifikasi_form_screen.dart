import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/laporan_pekerjaan_model.dart';
import '../../../data/services/verifikasi_service.dart';

class VerifikasiFormScreen extends StatefulWidget {
  final LaporanPekerjaanModel laporan;

  const VerifikasiFormScreen({super.key, required this.laporan});

  @override
  State<VerifikasiFormScreen> createState() => _VerifikasiFormScreenState();
}

class _VerifikasiFormScreenState extends State<VerifikasiFormScreen> {
  final _service = VerifikasiService();
  final _catatanController = TextEditingController();
  String _selectedStatus = 'disetujui';
  bool _isLoading = false;

  static const _statusOptions = [
    ('disetujui', 'Setujui', Colors.green),
    ('minta_revisi', 'Minta Revisi', Colors.blue),
    ('ditolak', 'Tolak', Colors.red),
  ];

  bool get _catatanRequired =>
      _selectedStatus == 'minta_revisi' || _selectedStatus == 'ditolak';

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_catatanRequired && _catatanController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Catatan wajib diisi untuk minta revisi / tolak.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _service.submit(
        idLaporan: widget.laporan.id,
        statusVerifikasi: _selectedStatus,
        catatanVerifikasi: _catatanController.text.trim().isNotEmpty
            ? _catatanController.text.trim()
            : null,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verifikasi berhasil disimpan.'),
          backgroundColor: Colors.green,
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
    final l = widget.laporan;
    final waktu = DateFormat('dd MMM yyyy, HH:mm', 'id').format(l.waktuLapor.toLocal());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Laporan'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Info laporan
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.penugasan?.area?.namaArea ?? 'Laporan #${l.id}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text('Petugas: ${l.petugas?.namaLengkap ?? '-'}',
                      style: const TextStyle(color: Colors.black54)),
                  Text('Waktu lapor: $waktu',
                      style: const TextStyle(color: Colors.black54)),
                  if (l.catatanPekerjaan != null) ...[
                    const SizedBox(height: 8),
                    Text('Catatan: ${l.catatanPekerjaan}'),
                  ],
                ],
              ),
            ),
          ),

          // Foto laporan
          if (l.foto.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Foto (${l.foto.length})',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: l.foto.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final url = l.foto[index].url ?? '';
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: url,
                      width: 120,
                      height: 120,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        width: 120,
                        color: Colors.grey[200],
                        child: const Icon(Icons.broken_image),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 20),
          const Text('Keputusan Verifikasi',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),

          // Pilihan status
          ..._statusOptions.map((option) {
            final (value, label, color) = option;
            return RadioListTile<String>(
              value: value,
              groupValue: _selectedStatus,
              onChanged: (v) => setState(() => _selectedStatus = v!),
              title: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
              activeColor: color,
              contentPadding: EdgeInsets.zero,
            );
          }),

          const SizedBox(height: 8),
          TextFormField(
            controller: _catatanController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: _catatanRequired ? 'Catatan (wajib)' : 'Catatan (opsional)',
              border: const OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),

          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isLoading ? null : _submit,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Simpan Verifikasi', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
