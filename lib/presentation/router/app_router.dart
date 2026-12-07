import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/home/manajemen_home_screen.dart';
import '../screens/home/petugas_home_screen.dart';
import '../screens/home/supervisor_home_screen.dart';

/// Widget root yang memutuskan halaman berdasarkan status auth dan peran.
class AppRouter extends StatelessWidget {
  const AppRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return switch (auth.status) {
      AuthStatus.unknown => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      AuthStatus.unauthenticated => const LoginScreen(),
      AuthStatus.authenticated => _buildHomeForRole(auth),
    };
  }

  Widget _buildHomeForRole(AuthProvider auth) {
    return switch (auth.currentUser?.peran) {
      'supervisor' => const SupervisorHomeScreen(),
      'petugas' => const PetugasHomeScreen(),
      'manajemen' => const ManajemenHomeScreen(),
      _ => const LoginScreen(),
    };
  }
}
