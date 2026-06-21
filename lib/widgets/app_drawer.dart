import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../constants/colors.dart';

class AppDrawer extends StatelessWidget {
  final String activeRoute;

  const AppDrawer({super.key, required this.activeRoute});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    if (user == null) return const SizedBox.shrink();

    // Check user permissions
    final bool canAccessHris = user.isSuperadmin || user.isAdminHrd;
    final bool canAccessPurchasingSetup =
        user.isSuperadmin || user.isAdminPurchasing;

    return Drawer(
      backgroundColor: AppColors.slate50,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drawer Header with User Profile Details
          Container(
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark,
                ],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: Text(
                    user.name[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.email,
                        style: const TextStyle(
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          user.roleId.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Navigation List
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _buildDrawerItem(
                  context: context,
                  icon: Icons.dashboard_outlined,
                  label: 'Main Dashboard',
                  route: '/dashboard',
                  isActive: activeRoute == '/dashboard',
                ),

                // HRIS Submodule
                if (canAccessHris) ...[
                  const Divider(height: 24, color: AppColors.slate200),
                  _buildSubheader('HRIS SERVICE'),
                  _buildDrawerItem(
                    context: context,
                    icon: Icons.analytics_outlined,
                    label: 'HRIS Stats',
                    route: '/hris',
                    isActive: activeRoute == '/hris',
                  ),
                  _buildDrawerItem(
                    context: context,
                    icon: Icons.people_outline,
                    label: 'Employees List',
                    route: '/employees',
                    isActive: activeRoute == '/employees',
                  ),
                  _buildDrawerItem(
                    context: context,
                    icon: Icons.account_tree_outlined,
                    label: 'Branch Hierarchy',
                    route: '/branches',
                    isActive: activeRoute == '/branches',
                  ),
                  _buildDrawerItem(
                    context: context,
                    icon: Icons.work_outline,
                    label: 'Position Hierarchy',
                    route: '/positions',
                    isActive: activeRoute == '/positions',
                  ),
                  if (user.isSuperadmin)
                    _buildDrawerItem(
                      context: context,
                      icon: Icons.manage_accounts_outlined,
                      label: 'Users Management',
                      route: '/users',
                      isActive: activeRoute == '/users',
                    ),
                ],

                // Purchasing Submodule — Setup (restricted to superadmin/admin_purchasing)
                if (canAccessPurchasingSetup) ...[
                  const Divider(height: 24, color: AppColors.slate200),
                  _buildSubheader('PURCHASING SERVICE'),
                  _buildDrawerItem(
                    context: context,
                    icon: Icons.analytics_outlined,
                    label: 'Purchasing Stats',
                    route: '/purchasing',
                    isActive: activeRoute == '/purchasing',
                  ),
                  _buildDrawerItem(
                    context: context,
                    icon: Icons.storefront_outlined,
                    label: 'Vendors Supplier',
                    route: '/vendors',
                    isActive: activeRoute == '/vendors',
                  ),
                  _buildDrawerItem(
                    context: context,
                    icon: Icons.inventory_2_outlined,
                    label: 'Items Catalog',
                    route: '/items',
                    isActive: activeRoute == '/items',
                  ),
                ],

                // Purchase Orders — accessible by ALL authenticated users (matches fe-host)
                if (!canAccessPurchasingSetup)
                  const Divider(height: 24, color: AppColors.slate200),
                if (!canAccessPurchasingSetup)
                  _buildSubheader('PURCHASING SERVICE'),
                _buildDrawerItem(
                  context: context,
                  icon: Icons.shopping_bag_outlined,
                  label: 'Purchase Orders',
                  route: '/purchase-orders',
                  isActive: activeRoute == '/purchase-orders',
                ),
              ],
            ),
          ),

          // Bottom Logout Option
          const Divider(height: 1, color: AppColors.slate200),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: ListTile(
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Keluar Aplikasi?'),
                    content: const Text(
                        'Apakah Anda yakin ingin keluar dari akun Anda?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Batal'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.rose,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Keluar'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await authProvider.logout();
                  if (context.mounted) {
                    Navigator.pushReplacementNamed(context, '/login');
                  }
                }
              },
              leading: const Icon(Icons.logout, color: AppColors.rose),
              title: const Text(
                'Logout',
                style: TextStyle(
                  color: AppColors.rose,
                  fontWeight: FontWeight.bold,
                ),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubheader(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 8, top: 4),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.slate400,
          fontWeight: FontWeight.bold,
          fontSize: 10,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String route,
    required bool isActive,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.primaryLight.withOpacity(0.5)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: () {
          if (isActive) {
            Navigator.pop(context); // Close drawer
          } else {
            Navigator.pushReplacementNamed(context, route);
          }
        },
        leading: Icon(
          icon,
          color: isActive ? AppColors.primary : AppColors.slate500,
          size: 22,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: isActive ? AppColors.primary : AppColors.slate700,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        dense: true,
      ),
    );
  }
}
