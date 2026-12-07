import 'package:flutter/material.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/petugas_service.dart';

/// Form tambah / edit petugas — supervisor only.
class PetugasFormScreen extends StatefulWidget {
  /// Null = tambah baru, tidak null = edit.
  final UserModel? petugas;

  const PetugasFormScreen({super.key, this.petugas});

  @override
  State<PetugasFormScreen> createState() => _PetugasFormScreenState();
}

class _PetugasFormScreenState extends State<PetugasFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = PetugasService();

  late final TextEditingController _namaController;
  late final TextEditingController _emailController;
  late final TextEditingController _teleponController;
  final TextEditingController _passwordController = TextEditingController();

  bool _isSaving = false;
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.petugas != null;
    _namaController =
        TextEditingController(text: widget.petugas?.namaLengkap ?? '');
    _emailController =
        TextEditingController(text: widget.petugas?.email ?? '');
    _teleponController =
        TextEditingController(text: widget.petugas?.nomorTelepon ?? '');
  }

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _teleponController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      if (_isEditMode) {
        await _service.update(
          id: widget.petugas!.id,
          namaLengkap: _namaController.text.trim(),
          email: _emailController.text.trim(),
          nomorTelepon: _teleponController.text.trim().isEmpty
              ? null
              : _teleponController.text.trim(),
        );
      } else {
        await _service.create(
          namaLengkap: _namaController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          nomorTelepon: _teleponController.text.trim().isEmpty
              ? null
              : _teleponController.text.trim(),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditMode
              ? 'Data petugas berhasil diperbarui.'
              : 'Petugas baru berhasil ditambahkan.'),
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
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Petugas' : 'Tambah Petugas'),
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
              // Nama Lengkap
              TextFormField(
                controller: _namaController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Nama lengkap wajib diisi.';
                  }
                  if (v.trim().length < 3) {
                    return 'Nama minimal 3 karakter.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Email
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Email wajib diisi.';
                  }
                  if (!v.contains('@')) {
                    return 'Format email tidak valid.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Nomor Telepon
              TextFormField(
                controller: _teleponController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor Telepon (opsional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
              ),
              const SizedBox(height: 16),

              // Password — hanya saat tambah baru
              if (!_isEditMode) ...[
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password *',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                    helperText: 'Minimal 8 karakter',
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Password wajib diisi.';
                    }
                    if (v.length < 8) {
                      return 'Password minimal 8 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
              ],

              // Tombol Simpan
              FilledButton.icon(
                onPressed: _isSaving ? null : _simpan,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(_isSaving
                    ? 'Menyimpan...'
                    : _isEditMode
                        ? 'Simpan Perubahan'
                        : 'Tambah Petugas'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1565C0),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
