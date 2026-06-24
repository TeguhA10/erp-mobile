import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../constants/colors.dart';
import '../app_routes.dart';

/// Route guard widget that mirrors the fe-host ProtectedRoute.jsx behavior.
///
/// Usage:
/// ```dart
/// '/hris': (context) => const ProtectedRoute(
///   allowedRoles: ['superadmin', 'admin_hrd'],
///   child: HrisDashboardScreen(),
/// ),
/// ```
class ProtectedRoute extends StatelessWidget {
  final Widget child;
  final List<String>? allowedRoles;

  const ProtectedRoute({
    super.key,
    required this.child,
    this.allowedRoles,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    // If still loading session, show a loader
    if (authProvider.isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    // If not authenticated, redirect to login
    if (!authProvider.isAuthenticated || user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, AppRoutes.login);
      });
      return const SizedBox.shrink();
    }

    // If allowedRoles is specified, check user's role
    if (allowedRoles != null && !allowedRoles!.contains(user.roleId)) {
      return Scaffold(
        backgroundColor: AppColors.slate50,
        appBar: AppBar(
          title: const Text(
            'Akses Ditolak',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.slate800,
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: AppColors.roseLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.block,
                    color: AppColors.rose,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  '403 — Forbidden',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                    color: AppColors.slate800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Anda tidak memiliki izin untuk mengakses halaman ini. '
                  'Silakan hubungi administrator jika Anda merasa ini sebuah kesalahan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.slate500,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
                  },
                  icon: const Icon(Icons.arrow_back, size: 16),
                  label: const Text('Kembali ke Dashboard'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // User is authenticated and authorized
    return child;
  }
}
