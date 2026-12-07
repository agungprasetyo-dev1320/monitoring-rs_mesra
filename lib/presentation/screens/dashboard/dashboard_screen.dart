import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/dashboard_provider.dart';
import '../penugasan/penugasan_otomatis_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dashboard = context.watch<DashboardProvider>();

    return RefreshIndicator(
      onRefresh: () => dashboard.loadAll(),
      child: dashboard.isLoading
          ? const Center(child: CircularProgressIndicator())
          : dashboard.errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            color: Colors.red, size: 48),
                        const SizedBox(height: 12),
                        Text(dashboard.errorMessage!,
                            textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => dashboard.loadAll(),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildWelcomeCard(auth),
                    const SizedBox(height: 20),
                    if (dashboard.penugasanData != null) ...[
                      _buildSectionTitle('Penugasan Hari Ini'),
                      const SizedBox(height: 10),
                      _buildStatsRow([
                        _StatItem(
                          'Dijadwalkan',
                          dashboard.penugasanData!['dijadwalkan'] ?? 0,
                          Colors.orange,
                          Icons.schedule,
                        ),
                        _StatItem(
                          'Dikerjakan',
                          dashboard.penugasanData!['dikerjakan'] ?? 0,
                          Colors.blue,
                          Icons.engineering,
                        ),
                        _StatItem(
                          'Selesai',
                          dashboard.penugasanData!['selesai'] ?? 0,
                          Colors.green,
                          Icons.check_circle,
                        ),
                      ]),
                    ],
                    if (auth.isSupervisor) ...[
                      const SizedBox(height: 24),
                      _buildSectionTitle('Atur Cepat'),
                      const SizedBox(height: 10),
                      _buildJadwalOtomatisCard(context),
                    ],
                  ],
                ),
    );
  }

  Widget _buildWelcomeCard(AuthProvider auth) {
    return Card(
      color: const Color(0xFF1565C0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Colors.white24,
              radius: 24,
              child: Icon(Icons.person, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selamat datang,',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.white70),
                  ),
                  Text(
                    auth.currentUser?.namaLengkap ?? '-',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    auth.currentUser?.peran.toUpperCase() ?? '',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context)
          .textTheme
          .titleMedium
          ?.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildJadwalOtomatisCard(BuildContext context) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => const PenugasanOtomatisScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFF1565C0).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calendar_month,
                  color: Color(0xFF1565C0),
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Buat Penugasan Harian',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Buat ${_totalSlotHarian} penugasan sekaligus '
                      'berdasarkan jadwal baku RS Mesra',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: const [
                        _JadwalChip(label: 'Koridor 2×', warna: Colors.indigo),
                        _JadwalChip(label: 'Rawat Inap 2×', warna: Colors.teal),
                        _JadwalChip(label: 'IGD 4×', warna: Colors.red),
                        _JadwalChip(label: 'Toilet 2×', warna: Colors.cyan),
                        _JadwalChip(label: 'ICU/NICU/VK 2×', warna: Colors.purple),
                        _JadwalChip(label: 'Sampah 3×', warna: Colors.brown),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.black38),
            ],
          ),
        ),
      ),
    );
  }

  static const int _totalSlotHarian = 15; // 2+2+4+2+2+3

  /// Baris 3 kotak statistik — ukuran sama rata dengan IntrinsicHeight
  Widget _buildStatsRow(List<_StatItem> items) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: i == 0 ? 0 : 4,
                right: i == items.length - 1 ? 0 : 4,
              ),
              child: _StatCard(item: item),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StatItem {
  final String label;
  final dynamic count;
  final Color color;
  final IconData icon;

  const _StatItem(this.label, this.count, this.color, this.icon);
}

class _StatCard extends StatelessWidget {
  final _StatItem item;

  const _StatCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, color: item.color, size: 22),
            const SizedBox(height: 6),
            Text(
              '${item.count}',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: item.color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _JadwalChip extends StatelessWidget {
  final String label;
  final Color warna;

  const _JadwalChip({required this.label, required this.warna});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: warna,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
