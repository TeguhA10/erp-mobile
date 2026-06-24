import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/employee_service.dart';
import '../../services/branch_service.dart';
import '../../services/position_service.dart';
import '../../models/employee.dart';
import '../../models/position.dart';
import '../../constants/colors.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/custom_loader.dart';
import 'employees/employee_detail_screen.dart';

class HrisDashboardScreen extends StatefulWidget {
  const HrisDashboardScreen({super.key});

  @override
  State<HrisDashboardScreen> createState() => _HrisDashboardScreenState();
}

class _HrisDashboardScreenState extends State<HrisDashboardScreen> {
  final EmployeeService _employeeService = EmployeeService();
  final BranchService _branchService = BranchService();
  final PositionService _positionService = PositionService();

  int _activeEmployees = 0;
  int _totalBranches = 0;
  int _totalDivisions = 0;
  List<Map<String, dynamic>> _divisionBreakdown = [];
  List<Map<String, dynamic>> _expiringContracts = [];
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      final results = await Future.wait([
        _employeeService.getAll(limit: 1000), // Load all for aggregates
        _branchService.getAll(),
        _positionService.getAll(),
      ]);

      final empRes = results[0] as Map<String, dynamic>;
      final branchList = results[1] as List;
      final positionList = results[2] as List<Position>;

      final List<Employee> empList = List<Employee>.from(empRes['data'] ?? []);
      final active =
          empList.where((e) => e.status.toLowerCase() == 'aktif').toList();
      final branchCount = branchList.length;

      // Extract unique divisions from positions
      final uniqueDivisions = positionList
          .map((p) => p.division)
          .where((div) => div.isNotEmpty)
          .toSet()
          .toList();
      final divisionCount = uniqueDivisions.length;

      final List<Map<String, dynamic>> breakdown =
          uniqueDivisions.map((divName) {
        final count = active
            .where((e) => e.division.toLowerCase() == divName.toLowerCase())
            .length;
        return {
          'name': divName,
          'count': count,
        };
      }).toList();
      breakdown
          .sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

      // Expiring contracts within 30 days of '2026-06-12' (matching fe-host)
      final today = DateTime.parse('2026-06-12');
      final thirtyDaysLater = today.add(const Duration(days: 30));

      final List<Map<String, dynamic>> expiring = [];
      for (var emp in active) {
        if (emp.contractEnd != null && emp.contractEnd!.isNotEmpty) {
          try {
            final end = DateTime.parse(emp.contractEnd!);
            if ((end.isAfter(today) || end.isAtSameMomentAs(today)) &&
                (end.isBefore(thirtyDaysLater) ||
                    end.isAtSameMomentAs(thirtyDaysLater))) {
              final diffDays = end.difference(today).inDays;
              expiring.add({
                'employee': emp,
                'daysLeft': diffDays,
              });
            }
          } catch (e) {
            // ignore date parsing errors
          }
        }
      }
      expiring.sort(
          (a, b) => (a['daysLeft'] as int).compareTo(b['daysLeft'] as int));

      setState(() {
        _activeEmployees = active.length;
        _totalBranches = branchCount;
        _totalDivisions = divisionCount;
        _divisionBreakdown = breakdown;
        _expiringContracts = expiring;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  String _formatDate(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return '-';
    try {
      final parsed = DateTime.parse(isoDate);
      return DateFormat('dd MMM yyyy', 'id_ID').format(parsed);
    } catch (e) {
      return isoDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Dashboard HRIS',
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
      drawer: const AppDrawer(activeRoute: '/hris'),
      body: _isLoading
          ? const CustomLoader()
          : _error.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 54, color: AppColors.rose),
                        const SizedBox(height: 16),
                        Text(
                          _error,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.rose,
                              fontSize: 14),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadDashboardStats,
                          child: const Text('Coba Lagi'),
                        )
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadDashboardStats,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // KPI widgets list
                        _buildOverviewCardGrid(),
                        const SizedBox(height: 24),

                        // Grid for Division Breakdown & Expiring Contracts
                        _buildDivisionBreakdownCard(),
                        const SizedBox(height: 20),

                        _buildExpiringContractsCard(),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildOverviewCardGrid() {
    return GridView.count(
      crossAxisCount: 3,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.05,
      children: [
        _buildSummaryCard(Icons.people_outline, AppColors.primary,
            'Karyawan Aktif', '$_activeEmployees'),
        _buildSummaryCard(Icons.storefront_outlined, AppColors.teal,
            'Jumlah Cabang', '$_totalBranches'),
        _buildSummaryCard(Icons.account_tree_outlined, Colors.purple,
            'Jumlah Divisi', '$_totalDivisions'),
      ],
    );
  }

  Widget _buildSummaryCard(
      IconData icon, Color color, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.slate900.withOpacity(0.015),
            blurRadius: 6,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.slate400,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.slate800,
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildDivisionBreakdownCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.badge_outlined, color: AppColors.primary, size: 18),
              SizedBox(width: 8),
              Text(
                'Karyawan per Divisi',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.slate800),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_divisionBreakdown.isEmpty)
            const Text(
              'Tidak ada data divisi.',
              style: TextStyle(color: AppColors.slate400, fontSize: 12),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _divisionBreakdown.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final div = _divisionBreakdown[index];
                final count = div['count'] as int;
                final percentage =
                    _activeEmployees > 0 ? (count / _activeEmployees) : 0.0;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            div['name'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.slate700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$count Karyawan',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: percentage,
                        minHeight: 8,
                        backgroundColor: AppColors.slate100,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildExpiringContractsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  color: AppColors.amber, size: 18),
              SizedBox(width: 8),
              Text(
                'Kontrak Berakhir (30 Hari)',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.slate800),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_expiringContracts.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    Icon(Icons.calendar_today_outlined,
                        size: 36, color: AppColors.slate300),
                    SizedBox(height: 8),
                    Text(
                      'Tidak ada kontrak yang berakhir dalam 30 hari ke depan.',
                      style: TextStyle(
                          color: AppColors.slate400,
                          fontSize: 11,
                          fontWeight: FontWeight.w500),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _expiringContracts.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = _expiringContracts[index];
                final Employee emp = item['employee'] as Employee;
                final int daysLeft = item['daysLeft'] as int;

                return InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            EmployeeDetailScreen(employeeId: emp.id),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.slate50.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primaryLight,
                          backgroundImage: emp.photo.startsWith('http')
                              ? NetworkImage(emp.photo)
                              : null,
                          child: !emp.photo.startsWith('http')
                              ? Text(
                                  emp.name.isNotEmpty
                                      ? emp.name[0].toUpperCase()
                                      : 'E',
                                  style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                emp.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.slate800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${emp.positionName} • ${emp.branchName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10, color: AppColors.slate500),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: daysLeft <= 15
                                    ? AppColors.roseLight
                                    : AppColors.amberLight,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: daysLeft <= 15
                                        ? AppColors.rose.withOpacity(0.2)
                                        : AppColors.amber.withOpacity(0.2)),
                              ),
                              child: Text(
                                '$daysLeft hari lagi',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: daysLeft <= 15
                                      ? AppColors.rose
                                      : AppColors.amberDark,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatDate(emp.contractEnd),
                              style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.slate400,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
