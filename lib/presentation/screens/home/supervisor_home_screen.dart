import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/dashboard_provider.dart';
import '../area/area_list_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../laporan_area_kotor/laporan_area_kotor_list_screen.dart';
import '../penugasan/penugasan_list_screen.dart';
import '../penugasan/penugasan_otomatis_screen.dart';
import '../petugas/petugas_list_screen.dart';
import '../verifikasi/verifikasi_list_screen.dart';

/// Shell navigasi untuk role SUPERVISOR — menggunakan Drawer.
class SupervisorHomeScreen extends StatefulWidget {
  const SupervisorHomeScreen({super.key});

  @override
  State<SupervisorHomeScreen> createState() => _SupervisorHomeScreenState();
}

class _SupervisorHomeScreenState extends State<SupervisorHomeScreen> {
  int _selectedIndex = 0;

  static const _screens = [
    DashboardScreen(),
    PenugasanListScreen(),
    VerifikasiListScreen(),
    LaporanAreaKotorListScreen(),
    AreaListScreen(),
    PetugasListScreen(),
  ];

  static const _menuItems = [
    _MenuItem(icon: Icons.dashboard,       label: 'Dashboard'),
    _MenuItem(icon: Icons.assignment,      label: 'Penugasan'),
    _MenuItem(icon: Icons.fact_check,      label: 'Verifikasi & Laporan'),
    _MenuItem(icon: Icons.warning_amber,   label: 'Area Kotor'),
    _MenuItem(icon: Icons.map,             label: 'Kelola Area'),
    _MenuItem(icon: Icons.people,          label: 'Kelola Petugas'),
  ];

  void _bukaJadwalOtomatis() {
    Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PenugasanOtomatisScreen()),
    ).then((created) {
      if (created == true) {
        // Kalau sedang di tab Penugasan, trigger reload dengan ganti ke index lain lalu balik
        if (_selectedIndex == 1) {
          setState(() => _selectedIndex = 0);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            setState(() => _selectedIndex = 1);
          });
        }
      }
    });
  }

  void _navigateTo(int index) {
    setState(() => _selectedIndex = index);
    Navigator.pop(context); // tutup drawer
  }

  Future<bool> _onWillPop() async {
    if (_selectedIndex != 0) {
      // Kalau bukan di Dashboard, kembali ke Dashboard
      setState(() => _selectedIndex = 0);
      return false;
    }
    // Sudah di Dashboard → tampilkan konfirmasi keluar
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

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final currentMenu = _menuItems[_selectedIndex];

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
      appBar: AppBar(
        title: Text(currentMenu.label),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        // Tombol hamburger ☰ otomatis muncul karena ada drawer
        actions: [
          if (_selectedIndex == 0)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: () => context.read<DashboardProvider>().loadAll(),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'logout') context.read<AuthProvider>().logout();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Text(
                  user?.namaLengkap ?? '',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'logout', child: Text('Logout')),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        child: Column(
          children: [
            // Header drawer
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF1565C0)),
              accountName: Text(
                user?.namaLengkap ?? 'Supervisor',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16),
              ),
              accountEmail: Text(user?.email ?? ''),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(
                  user?.namaLengkap.isNotEmpty == true
                      ? user!.namaLengkap[0].toUpperCase()
                      : 'S',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1565C0),
                  ),
                ),
              ),
            ),

            // Menu items
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // Menu utama
                  ...List.generate(_menuItems.length, (index) {
                    final item = _menuItems[index];
                    final isSelected = _selectedIndex == index;

                    return ListTile(
                      leading: Icon(
                        item.icon,
                        color: isSelected
                            ? const Color(0xFF1565C0)
                            : Colors.black54,
                      ),
                      title: Text(
                        item.label,
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? const Color(0xFF1565C0)
                              : Colors.black87,
                        ),
                      ),
                      selected: isSelected,
                      selectedTileColor:
                          const Color(0xFF1565C0).withValues(alpha: 0.08),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 2),
                      onTap: () => _navigateTo(index),
                    );
                  }),

                  const Divider(indent: 16, endIndent: 16),
                ],
              ),
            ),

            const Divider(height: 1),

            // Tombol logout di bawah drawer
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout',
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                context.read<AuthProvider>().logout();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
      body: IndexedStack(index: _selectedIndex, children: _screens),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;

  const _MenuItem({required this.icon, required this.label});
}
