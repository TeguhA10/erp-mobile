import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/employee_service.dart';
import '../../../services/branch_service.dart';
import '../../../models/employee.dart';
import '../../../models/branch.dart';
import '../../../constants/colors.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/custom_loader.dart';
import 'employee_detail_screen.dart';
import 'employee_form_screen.dart';

class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({super.key});

  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}


class _EmployeeListScreenState extends State<EmployeeListScreen> {
  final EmployeeService _employeeService = EmployeeService();
  final BranchService _branchService = BranchService();

  List<Employee> _employees = [];
  List<Branch> _branches = [];
  bool _isLoading = true;

  // Search and filter states
  final TextEditingController _searchController = TextEditingController();
  int? _selectedBranchId;
  String? _selectedStatus = '';
  String? _selectedLevel = '';
  
  // Pagination
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchEmployees();
    _fetchBranches();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchBranches() async {
    try {
      final list = await _branchService.getAll();
      setState(() => _branches = list);
    } catch (e) {
      // ignore
    }
  }

  Future<void> _fetchEmployees() async {
    try {
      setState(() => _isLoading = true);
      final res = await _employeeService.getAll(
        page: _currentPage,
        limit: 10,
        search: _searchController.text.trim(),
        branchId: _selectedBranchId,
        status: _selectedStatus,
        level: _selectedLevel,
      );

      setState(() {
        _employees = res['data'] as List<Employee>;
        final meta = res['meta'] as Map<String, dynamic>;
        _currentPage = meta['page'] ?? 1;
        _totalPages = meta['totalPages'] ?? 1;
        _totalCount = meta['total'] ?? 0;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat karyawan: $e')),
        );
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedBranchId = null;
      _selectedStatus = '';
      _selectedLevel = '';
      _currentPage = 1;
    });
    _fetchEmployees();
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter Karyawan',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.slate800),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            _selectedBranchId = null;
                            _selectedStatus = '';
                            _selectedLevel = '';
                          });
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Branch Filter
                  const Text('CABANG', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.slate500)),
                  DropdownButton<int?>(
                    value: _selectedBranchId,
                    isExpanded: true,
                    hint: const Text('Semua Cabang', style: TextStyle(fontSize: 13)),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Semua Cabang', style: TextStyle(fontSize: 13))),
                      ..._branches.map((b) => DropdownMenuItem<int?>(
                            value: b.id,
                            child: Text('${b.name} (${b.code})', style: const TextStyle(fontSize: 13)),
                          )),
                    ],
                    onChanged: (val) {
                      setModalState(() => _selectedBranchId = val);
                    },
                  ),
                  const SizedBox(height: 12),

                  // Level Filter
                  const Text('JABATAN LEVEL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.slate500)),
                  DropdownButton<String?>(
                    value: _selectedLevel == '' ? null : _selectedLevel,
                    isExpanded: true,
                    hint: const Text('Semua Level', style: TextStyle(fontSize: 13)),
                    items: const [
                      DropdownMenuItem<String?>(value: null, child: Text('Semua Level', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem<String?>(value: 'Director', child: Text('Director', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem<String?>(value: 'Manager', child: Text('Manager', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem<String?>(value: 'Supervisor', child: Text('Supervisor', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem<String?>(value: 'Staff', child: Text('Staff', style: TextStyle(fontSize: 13))),
                    ],
                    onChanged: (val) {
                      setModalState(() => _selectedLevel = val ?? '');
                    },
                  ),
                  const SizedBox(height: 12),

                  // Status Filter
                  const Text('STATUS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.slate500)),
                  DropdownButton<String?>(
                    value: _selectedStatus == '' ? null : _selectedStatus,
                    isExpanded: true,
                    hint: const Text('Semua Status', style: TextStyle(fontSize: 13)),
                    items: const [
                      DropdownMenuItem<String?>(value: null, child: Text('Semua Status', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem<String?>(value: 'aktif', child: Text('Aktif', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem<String?>(value: 'nonaktif', child: Text('Nonaktif', style: TextStyle(fontSize: 13))),
                    ],
                    onChanged: (val) {
                      setModalState(() => _selectedStatus = val ?? '');
                    },
                  ),
                  const SizedBox(height: 24),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      setState(() {
                        _currentPage = 1;
                      });
                      Navigator.pop(context);
                      _fetchEmployees();
                    },
                    child: const Text('Terapkan Filter', style: TextStyle(fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    final bool canWrite = user != null && (user.isSuperadmin || user.isAdminHrd);

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Daftar Karyawan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt_outlined),
            onPressed: _showFilterBottomSheet,
          ),
          if (_selectedBranchId != null || _selectedStatus!.isNotEmpty || _selectedLevel!.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.filter_alt_off, color: AppColors.rose),
              onPressed: _clearFilters,
            )
        ],
      ),
      drawer: const AppDrawer(activeRoute: '/employees'),
      body: Column(
        children: [
          // Search Card
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau NIK...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      fillColor: AppColors.slate50,
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (val) {
                      setState(() => _currentPage = 1);
                      _fetchEmployees();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.search, size: 20),
                  onPressed: () {
                    setState(() => _currentPage = 1);
                    _fetchEmployees();
                  },
                ),
              ],
            ),
          ),
          
          // Employees List
          Expanded(
            child: _isLoading
                ? const CustomLoader()
                : _employees.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.people_outline, size: 64, color: AppColors.slate300),
                            const SizedBox(height: 16),
                            const Text(
                              'Tidak ada data karyawan ditemukan',
                              style: TextStyle(color: AppColors.slate500, fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                            if (_selectedBranchId != null || _selectedStatus!.isNotEmpty || _selectedLevel!.isNotEmpty || _searchController.text.isNotEmpty)
                              TextButton(
                                onPressed: _clearFilters,
                                child: const Text('Reset Pencarian & Filter'),
                              )
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchEmployees,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _employees.length,
                          itemBuilder: (context, index) {
                            final emp = _employees[index];
                            return _buildEmployeeCard(emp);
                          },
                        ),
                      ),
          ),
          
          // Pagination Footer Row
          if (!_isLoading && _totalPages > 1)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Menampilkan ${_employees.length} dari $_totalCount',
                    style: const TextStyle(color: AppColors.slate500, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: _currentPage > 1
                            ? () {
                                setState(() => _currentPage--);
                                _fetchEmployees();
                              }
                            : null,
                      ),
                      Text(
                        '$_currentPage / $_totalPages',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: _currentPage < _totalPages
                            ? () {
                                setState(() => _currentPage++);
                                _fetchEmployees();
                              }
                            : null,
                      ),
                    ],
                  )
                ],
              ),
            )
        ],
      ),
      floatingActionButton: canWrite
          ? FloatingActionButton(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const EmployeeFormScreen()),
                );
                if (result == true) {
                  _fetchEmployees();
                }
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildEmployeeCard(Employee emp) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.slate900.withOpacity(0.01),
            blurRadius: 8,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EmployeeDetailScreen(employeeId: emp.id),
            ),
          ).then((value) => _fetchEmployees());
        },
        leading: CircleAvatar(
          radius: 26,
          backgroundColor: AppColors.primaryLight,
          backgroundImage: emp.photo.startsWith('http') ? NetworkImage(emp.photo) : null,
          child: !emp.photo.startsWith('http')
              ? Text(
                  emp.name.isNotEmpty ? emp.name[0].toUpperCase() : 'E',
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
                )
              : null,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                emp.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.slate800),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(status: emp.status),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'NIK: ${emp.nomorIndukKaryawan}',
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.slate500, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.store_outlined, size: 13, color: AppColors.slate400),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      emp.branchName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.slate500),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.work_outline, size: 13, color: AppColors.slate400),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '${emp.positionName} (${emp.level})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.slate500),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.slate300),
      ),
    );
  }
}
