import 'package:flutter/material.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/area_model.dart';
import '../../../data/services/area_service.dart';

class AreaFormScreen extends StatefulWidget {
  final AreaModel? area; // null = tambah baru, non-null = edit

  const AreaFormScreen({super.key, this.area});

  @override
  State<AreaFormScreen> createState() => _AreaFormScreenState();
}

class _AreaFormScreenState extends State<AreaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = AreaService();
  late final TextEditingController _kodeController;
  late final TextEditingController _namaController;
  late final TextEditingController _jenisController;
  late final TextEditingController _lokasiController;
  late final TextEditingController _deskripsiController;
  bool _isLoading = false;

  bool get _isEditing => widget.area != null;

  @override
  void initState() {
    super.initState();
    final a = widget.area;
    _kodeController = TextEditingController(text: a?.kodeArea ?? '');
    _namaController = TextEditingController(text: a?.namaArea ?? '');
    _jenisController = TextEditingController(text: a?.jenisArea ?? '');
    _lokasiController = TextEditingController(text: a?.lokasi ?? '');
    _deskripsiController = TextEditingController(text: a?.deskripsi ?? '');
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _jenisController.dispose();
    _lokasiController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      if (_isEditing) {
        await _service.update(
          id: widget.area!.id,
          kodeArea: _kodeController.text.trim(),
          namaArea: _namaController.text.trim(),
          jenisArea: _jenisController.text.trim(),
          lokasi: _lokasiController.text.trim().isNotEmpty ? _lokasiController.text.trim() : null,
          deskripsi:
              _deskripsiController.text.trim().isNotEmpty ? _deskripsiController.text.trim() : null,
        );
      } else {
        await _service.create(
          kodeArea: _kodeController.text.trim(),
          namaArea: _namaController.text.trim(),
          jenisArea: _jenisController.text.trim(),
          lokasi: _lokasiController.text.trim().isNotEmpty ? _lokasiController.text.trim() : null,
          deskripsi:
              _deskripsiController.text.trim().isNotEmpty ? _deskripsiController.text.trim() : null,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Area berhasil diperbarui.' : 'Area berhasil ditambahkan.'),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Area' : 'Tambah Area'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildField(_kodeController, 'Kode Area', required: true),
              const SizedBox(height: 12),
              _buildField(_namaController, 'Nama Area', required: true),
              const SizedBox(height: 12),
              _buildField(_jenisController, 'Jenis Area', required: true,
                  hint: 'Contoh: Rawat Inap, IGD, Koridor'),
              const SizedBox(height: 12),
              _buildField(_lokasiController, 'Lokasi', hint: 'Lantai / Gedung'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deskripsiController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  border: OutlineInputBorder(),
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
                    : Text(_isEditing ? 'Simpan Perubahan' : 'Tambah Area',
                        style: const TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String label, {
    bool required = false,
    String? hint,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        hintText: hint,
      ),
      validator: required
          ? (v) => (v == null || v.trim().isEmpty) ? '$label wajib diisi.' : null
          : null,
    );
  }
}
