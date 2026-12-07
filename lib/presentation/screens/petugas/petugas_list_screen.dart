import 'package:flutter/material.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/petugas_service.dart';
import 'petugas_form_screen.dart';

/// Layar kelola petugas — supervisor only.
class PetugasListScreen extends StatefulWidget {
  const PetugasListScreen({super.key});

  @override
  State<PetugasListScreen> createState() => _PetugasListScreenState();
}

class _PetugasListScreenState extends State<PetugasListScreen> {
  final _service = PetugasService();
  List<UserModel> _list = [];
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
      _list = await _service.getAll();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Error: $e';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleStatus(UserModel petugas) async {
    try {
      await _service.toggleStatus(petugas.id, !petugas.statusAktif);
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _hapus(UserModel petugas) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Petugas'),
        content: Text(
            'Yakin ingin menghapus ${petugas.namaLengkap}? Aksi ini tidak bisa dibatalkan.'),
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
      await _service.delete(petugas.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${petugas.namaLengkap} berhasil dihapus.'),
          backgroundColor: Colors.green,
        ),
      );
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Petugas'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PetugasFormScreen()),
        ).then((_) => _load()),
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Petugas'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline,
                              color: Colors.red, size: 48),
                          const SizedBox(height: 12),
                          Text(_error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.red)),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _list.isEmpty
                    ? const Center(child: Text('Belum ada petugas.'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                        itemCount: _list.length,
                        itemBuilder: (context, index) {
                          final petugas = _list[index];
                          return _PetugasCard(
                            petugas: petugas,
                            onEdit: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    PetugasFormScreen(petugas: petugas),
                              ),
                            ).then((_) => _load()),
                            onToggle: () => _toggleStatus(petugas),
                            onHapus: () => _hapus(petugas),
                          );
                        },
                      ),
      ),
    );
  }
}

class _PetugasCard extends StatelessWidget {
  final UserModel petugas;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onHapus;

  const _PetugasCard({
    required this.petugas,
    required this.onEdit,
    required this.onToggle,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final aktif = petugas.statusAktif;
    const blue = Color(0xFF1565C0);

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      elevation: aktif ? 1 : 0.5,
      color: aktif ? Colors.white : Colors.grey.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: aktif
              ? blue.withValues(alpha: 0.15)
              : Colors.grey.withValues(alpha: 0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            // Avatar inisial
            CircleAvatar(
              radius: 18,
              backgroundColor: aktif
                  ? blue.withValues(alpha: 0.12)
                  : Colors.grey.withValues(alpha: 0.12),
              child: Text(
                petugas.namaLengkap.isNotEmpty
                    ? petugas.namaLengkap[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: aktif ? blue : Colors.grey,
                ),
              ),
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
                          petugas.namaLengkap,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: aktif ? Colors.black87 : Colors.black38,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: aktif
                              ? Colors.green.withValues(alpha: 0.1)
                              : Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          aktif ? 'Aktif' : 'Nonaktif',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: aktif ? Colors.green : Colors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    petugas.email,
                    style: const TextStyle(
                        fontSize: 11, color: Colors.black45),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (petugas.nomorTelepon != null)
                    Text(
                      petugas.nomorTelepon!,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.black45),
                    ),
                ],
              ),
            ),

            // Menu
            SizedBox(
              width: 32,
              height: 32,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                iconSize: 18,
                icon: const Icon(Icons.more_vert, color: Colors.black45),
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      onEdit();
                    case 'toggle':
                      onToggle();
                    case 'hapus':
                      onHapus();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(children: [
                      Icon(Icons.edit, size: 16, color: Color(0xFF1565C0)),
                      SizedBox(width: 10),
                      Text('Edit'),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Row(children: [
                      Icon(
                        aktif ? Icons.block : Icons.check_circle_outline,
                        size: 16,
                        color: aktif ? Colors.orange : Colors.green,
                      ),
                      const SizedBox(width: 10),
                      Text(aktif ? 'Nonaktifkan' : 'Aktifkan'),
                    ]),
                  ),
                  const PopupMenuItem(
                    value: 'hapus',
                    child: Row(children: [
                      Icon(Icons.delete_outline,
                          size: 16, color: Colors.red),
                      SizedBox(width: 10),
                      Text('Hapus',
                          style: TextStyle(color: Colors.red)),
                    ]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
