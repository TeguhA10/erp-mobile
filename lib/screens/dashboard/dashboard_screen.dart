import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/employee_service.dart';
import '../../services/branch_service.dart';
import '../../services/vendor_service.dart';
import '../../services/purchase_order_service.dart';
import '../../constants/colors.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/custom_loader.dart';
import '../../app_routes.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final EmployeeService _employeeService = EmployeeService();
  final BranchService _branchService = BranchService();
  final VendorService _vendorService = VendorService();
  final PurchaseOrderService _poService = PurchaseOrderService();

  int _activeEmployees = 0;
  int _totalBranches = 0;
  int _activeVendors = 0;
  double _totalPoValue = 0.0;
  int _pendingPos = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    try {
      setState(() => _isLoading = true);
      
      final results = await Future.wait([
        _employeeService.getAll(limit: 1, status: 'aktif'),
        _branchService.getAll(),
        _vendorService.getAll(limit: 1, status: 'active'),
        _poService.getAll(limit: 1000),
      ]);

      final empRes = results[0] as Map<String, dynamic>;
      final branchList = results[1] as List;
      final vendorRes = results[2] as Map<String, dynamic>;
      final poRes = results[3] as Map<String, dynamic>;

      final activeEmps = empRes['meta']['total'] as int? ?? 0;
      final totalBranches = branchList.length;
      final activeVendors = vendorRes['meta']['total'] as int? ?? 0;

      final poList = poRes['data'] as List? ?? [];
      final pending = poList.where((po) => po.status == 'Submitted').length;
      final totalVal = poList
          .where((po) => po.status != 'Cancelled' && po.status != 'Rejected')
          .fold<double>(0.0, (sum, po) => sum + po.totalAmount);

      setState(() {
        _activeEmployees = activeEmps;
        _totalBranches = totalBranches;
        _activeVendors = activeVendors;
        _totalPoValue = totalVal;
        _pendingPos = pending;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat statistik dashboard: $e')),
        );
      }
    }
  }

  String _formatRupiah(double val) {
    final format = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return format.format(val);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'ERP Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDashboardStats,
          )
        ],
      ),
      drawer: const AppDrawer(activeRoute: '/dashboard'),
      body: RefreshIndicator(
        onRefresh: _loadDashboardStats,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Welcome Banner Widget
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF312E81), Color(0xFF1E1B4B)], // Indigo 900 to 950
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.slate900.withOpacity(0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    )
                  ]
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white12,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_user, color: Colors.indigoAccent, size: 14),
                          SizedBox(width: 6),
                          Text(
                            'Sistem ERP Terintegrasi',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Selamat Datang,\n${user?.name ?? 'Karyawan'}!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Kelola data karyawan, rantai cabang, relasi vendor supplier, dan persetujuan purchase order langsung dari perangkat mobile Anda.',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Subheading
              const Text(
                'RINGKASAN STATISTIK UTAMA',
                style: TextStyle(
                  color: AppColors.slate400,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 12),

              // KPI Stats Grid
              _isLoading
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40.0),
                      child: CustomLoader(),
                    )
                  : GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.3,
                      children: [
                        _buildStatCard(
                          icon: Icons.people,
                          iconColor: AppColors.primary,
                          bgColor: AppColors.primaryLight.withOpacity(0.4),
                          label: 'Karyawan Aktif',
                          value: '$_activeEmployees',
                        ),
                        _buildStatCard(
                          icon: Icons.store,
                          iconColor: AppColors.teal,
                          bgColor: AppColors.tealLight.withOpacity(0.4),
                          label: 'Total Cabang',
                          value: '$_totalBranches',
                        ),
                        _buildStatCard(
                          icon: Icons.business_center,
                          iconColor: AppColors.amber,
                          bgColor: AppColors.amberLight.withOpacity(0.4),
                          label: 'Vendor Aktif',
                          value: '$_activeVendors',
                        ),
                        _buildStatCard(
                          icon: Icons.shopping_bag,
                          iconColor: AppColors.rose,
                          bgColor: AppColors.roseLight.withOpacity(0.4),
                          label: 'Transaksi PO',
                          value: _formatRupiah(_totalPoValue),
                          isCompactText: true,
                        ),
                      ],
                    ),
              
              const SizedBox(height: 20),
              
              // Pending Actions banner if any POs are pending
              if (!_isLoading && _pendingPos > 0)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.amberLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.amber.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.pending_actions, color: AppColors.amber, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Persetujuan Purchase Order',
                              style: TextStyle(
                                color: AppColors.amberDark,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'Ada $_pendingPos PO baru yang memerlukan review dan persetujuan Anda.',
                              style: const TextStyle(
                                color: AppColors.amberDark,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacementNamed(context, AppRoutes.purchaseOrders);
                        },
                        child: const Text('Review', style: TextStyle(color: AppColors.amberDark, fontWeight: FontWeight.bold)),
                      )
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String label,
    required String value,
    bool isCompactText = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.slate900.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          )
        ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.slate400,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.slate800,
                  fontSize: isCompactText ? 14 : 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}
