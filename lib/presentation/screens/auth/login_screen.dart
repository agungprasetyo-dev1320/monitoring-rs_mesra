import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/server_detector.dart';
import '../../../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isDetecting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLoginPressed() async {
    if (!_formKey.currentState!.validate()) return;

    // Auto-detect server aktif sebelum login
    setState(() => _isDetecting = true);
    final detectedUrl = await autoDetectAndSetServer();
    if (mounted) setState(() => _isDetecting = false);

    if (detectedUrl == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat terhubung ke server.\nPastikan Laragon aktif dan HP satu jaringan.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'Login gagal.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showServerSettings() async {
    final currentUrl = ApiClient.instance.currentBaseUrl;
    final controller = TextEditingController(text: currentUrl);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.dns, color: Color(0xFF1565C0), size: 20),
            SizedBox(width: 8),
            Text('Pengaturan Server', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Input manual
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'URL Server',
                  hintText: 'http://192.168.x.x/Kebersihan-RS-Mesra/public/api',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.link, size: 18),
                ),
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 12),
              const Text(
                'Atau pilih URL cepat:',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 6),
              // Daftar kandidat
              ...kBaseUrlCandidates.map((url) {
                final label = url.contains('10.75') ? 'Hotspot HP' :
                               url.contains('192.168.101') ? 'WiFi (101.x)' : url;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Radio<String>(
                    value: url,
                    groupValue: controller.text,
                    onChanged: (v) {
                      controller.text = v!;
                      (ctx as Element).markNeedsBuild();
                    },
                  ),
                  title: Text(label, style: const TextStyle(fontSize: 13)),
                  subtitle: Text(
                    url.replaceAll('/Kebersihan-RS-Mesra/public/api', ''),
                    style: const TextStyle(fontSize: 11),
                  ),
                  onTap: () => controller.text = url,
                );
              }),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final url = controller.text.trim();
              if (url.isEmpty) return;
              await ApiClient.instance.setBaseUrl(url);
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Server diubah ke:\n$url'),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.local_hospital,
                          size: 72, color: Color(0xFF1565C0)),
                      const SizedBox(height: 16),
                      Text(
                        'Monitoring Kebersihan\nRS Mesra',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1565C0),
                            ),
                      ),
                      const SizedBox(height: 40),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Email wajib diisi.';
                          }
                          if (!value.contains('@')) {
                            return 'Format email tidak valid.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password wajib diisi.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: isLoading || _isDetecting ? null : _onLoginPressed,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: isLoading || _isDetecting
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    _isDetecting ? 'Mencari server...' : 'Masuk...',
                                    style: const TextStyle(fontSize: 15),
                                  ),
                                ],
                              )
                            : const Text('Masuk',
                                style: TextStyle(fontSize: 16)),
                      ),
                      const SizedBox(height: 24),

                      // Info server aktif
                      Center(
                        child: GestureDetector(
                          onTap: _showServerSettings,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.dns,
                                  size: 13, color: Colors.black38),
                              const SizedBox(width: 4),
                              Text(
                                ApiClient.instance.currentBaseUrl
                                    .replaceAll(
                                        '/Kebersihan-RS-Mesra/public/api',
                                        '')
                                    .replaceAll('http://', ''),
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.black38),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.edit,
                                  size: 11, color: Colors.black38),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Tombol pengaturan server di pojok kanan atas
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.settings, color: Colors.black38),
                tooltip: 'Pengaturan Server',
                onPressed: _showServerSettings,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
