import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/employee_service.dart';
import '../../../models/employee.dart';
import '../../../constants/colors.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/custom_loader.dart';
import '../../../utils/type_parser.dart';
import 'employee_form_screen.dart';

class EmployeeDetailScreen extends StatefulWidget {
  final int employeeId;

  const EmployeeDetailScreen({super.key, required this.employeeId});

  @override
  State<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends State<EmployeeDetailScreen> {
  final EmployeeService _employeeService = EmployeeService();
  
  Employee? _employee;
  Map<String, dynamic>? _orgTree;
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      final emp = await _employeeService.getById(widget.employeeId);
      Map<String, dynamic>? org;
      try {
        org = await _employeeService.getOrgTree(widget.employeeId);
      } catch (e) {
        // ignore tree load errors
      }

      setState(() {
        _employee = emp;
        _orgTree = org;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteEmployee() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Karyawan?'),
        content: Text('Apakah Anda yakin ingin menghapus data karyawan "${_employee?.name}"? Tindakan ini tidak dapat dibatalkan.'),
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
            child: const Text('Hapus Karyawan'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        setState(() => _isLoading = true);
        await _employeeService.delete(widget.employeeId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Data karyawan berhasil dihapus'), backgroundColor: AppColors.teal),
          );
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menghapus karyawan: $e'), backgroundColor: AppColors.rose),
          );
        }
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
    final user = Provider.of<AuthProvider>(context).user;
    final bool canWrite = user != null && (user.isSuperadmin || user.isAdminHrd);

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Detail Karyawan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          if (canWrite && _employee != null) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EmployeeFormScreen(employee: _employee),
                  ),
                );
                if (result == true) {
                  _fetchDetails();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.rose),
              onPressed: _deleteEmployee,
            ),
          ]
        ],
      ),
      body: _isLoading
          ? const CustomLoader()
          : _error.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 54, color: AppColors.rose),
                        const SizedBox(height: 16),
                        Text(
                          _error,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.rose, fontSize: 14),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _fetchDetails,
                          child: const Text('Coba Lagi'),
                        )
                      ],
                    ),
                  ),
                )
              : _employee == null
                  ? const Center(child: Text('Karyawan tidak ditemukan'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header Profile Info Card
                          _buildProfileHeaderCard(),
                          const SizedBox(height: 20),
                          
                          // Tab/Section Details
                          _buildSectionTitle('INFORMASI PRIBADI & KONTAK'),
                          _buildPersonalDetailsCard(),
                          const SizedBox(height: 20),
                          
                          _buildSectionTitle('INFORMASI PEKERJAAN'),
                          _buildJobDetailsCard(),
                          const SizedBox(height: 20),
                          
                          _buildSectionTitle('INFORMASI KONTRAK KERJA'),
                          _buildContractDetailsCard(),
                          const SizedBox(height: 20),
                          
                          _buildSectionTitle('STRUKTUR ORGANISASI'),
                          _buildHierarchyCard(),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.slate400,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildProfileHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.slate900.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.primaryLight,
            backgroundImage: _employee!.photo.startsWith('http') ? NetworkImage(_employee!.photo) : null,
            child: !_employee!.photo.startsWith('http')
                ? Text(
                    _employee!.name.isNotEmpty ? _employee!.name[0].toUpperCase() : 'E',
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 24),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _employee!.name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.slate800),
                ),
                const SizedBox(height: 4),
                Text(
                  _employee!.positionName,
                  style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    StatusBadge(status: _employee!.status),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.slate100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _employee!.level,
                        style: const TextStyle(fontSize: 10, color: AppColors.slate500, fontWeight: FontWeight.bold),
                      ),
                    )
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPersonalDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildDetailRow(Icons.badge_outlined, 'Nomor Induk Karyawan', _employee!.nomorIndukKaryawan, isMono: true),
          const Divider(height: 24),
          _buildDetailRow(Icons.email_outlined, 'Alamat Email', _employee!.email),
          const Divider(height: 24),
          _buildDetailRow(Icons.place_outlined, 'Alamat Tinggal', _employee!.alamat),
        ],
      ),
    );
  }

  Widget _buildJobDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildDetailRow(Icons.work_outline, 'Jabatan Struktural', _employee!.positionName),
          const Divider(height: 24),
          _buildDetailRow(Icons.grid_view, 'Divisi / Departemen', _employee!.division),
          const Divider(height: 24),
          _buildDetailRow(Icons.layers_outlined, 'Level Posisi', _employee!.level),
          const Divider(height: 24),
          _buildDetailRow(Icons.store_outlined, 'Cabang Penempatan', _employee!.branchName),
        ],
      ),
    );
  }

  Widget _buildContractDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildDetailRow(Icons.calendar_today_outlined, 'Tanggal Bergabung', _formatDate(_employee!.tanggalGabung)),
          const Divider(height: 24),
          _buildDetailRow(Icons.history_edu_outlined, 'Mulai Kontrak Kerja', _formatDate(_employee!.contractStart)),
          const Divider(height: 24),
          _buildDetailRow(Icons.timer_off_outlined, 'Akhir Kontrak Kerja', _formatDate(_employee!.contractEnd)),
        ],
      ),
    );
  }

  Widget _buildHierarchyCard() {
    if (_orgTree == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: const Text(
          'Data pohon organisasi tidak tersedia.',
          style: TextStyle(color: AppColors.slate400, fontSize: 12),
          textAlign: TextAlign.center,
        ),
      );
    }

    final supervisorChain = _orgTree!['supervisor_chain'] as List? ?? [];
    final employeeNode = _orgTree!['employee'] as Map? ?? _orgTree!['self'] as Map?;
    final directReports = (_orgTree!['direct_reports'] ?? _orgTree!['children']) as List? ?? [];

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
          // 1. Supervisor Chain (Rantai Atasan)
          if (supervisorChain.isNotEmpty) ...[
            const Row(
              children: [
                Icon(Icons.arrow_upward, color: AppColors.primary, size: 16),
                SizedBox(width: 8),
                Text(
                  'Rantai Atasan (Supervisor Chain)',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.slate400),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...supervisorChain.map((node) {
              final nodeMap = node as Map<String, dynamic>;
              final positionMap = nodeMap['position'] as Map<String, dynamic>?;
              final employeesList = nodeMap['employees'] as List? ?? [];
              
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.slate50.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.slate100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            TypeParser.asString(positionMap?['name'] ?? 'Position'),
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Level ${positionMap?['level'] ?? '-'} • ${positionMap?['division'] ?? '-'}',
                          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.slate400),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (employeesList.isNotEmpty)
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: employeesList.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          return _buildHierarchyEmployeeCard(employeesList[index] as Map<String, dynamic>);
                        },
                      )
                    else
                      const Text(
                        '(Posisi Kosong / Belum ada pejabat)',
                        style: TextStyle(fontSize: 10, color: AppColors.slate400, fontStyle: FontStyle.italic),
                      ),
                  ],
                ),
              );
            }),
            const Divider(height: 24),
          ],

          // 2. Main Employee Node
          if (employeeNode != null) ...[
            const Text(
              'Karyawan Utama',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.slate400),
            ),
            const SizedBox(height: 8),
            _buildHierarchyEmployeeCard(Map<String, dynamic>.from(employeeNode)),
            const SizedBox(height: 16),
          ],

          // 3. Direct Reports (Bawahan Langsung)
          const Row(
            children: [
              Icon(Icons.arrow_downward, color: AppColors.primary, size: 16),
              SizedBox(width: 8),
              Text(
                'Bawahan Langsung (Direct Reports)',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.slate400),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (directReports.isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: directReports.length,
              separatorBuilder: (context, index) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                return _buildHierarchyEmployeeCard(Map<String, dynamic>.from(directReports[index]));
              },
            )
          else
            const Text(
              'Karyawan ini tidak memiliki bawahan langsung.',
              style: TextStyle(fontSize: 11, color: AppColors.slate400, fontStyle: FontStyle.italic),
            ),
        ],
      ),
    );
  }

  Widget _buildHierarchyEmployeeCard(Map<String, dynamic> empData) {
    final int empId = TypeParser.asInt(empData['id']);
    final String name = TypeParser.asString(empData['nama_lengkap'] ?? empData['name']);
    final String nik = TypeParser.asString(empData['nomor_induk_karyawan'] ?? '-');
    final String photo = TypeParser.asString(empData['photo'] ?? 'https://plus.unsplash.com/premium_vector-1682269287900-d96e9a6c188b?auto=format&fit=crop&w=256&h=256&q=80');
    final String posName = TypeParser.asString(empData['position']?['name'] ?? empData['position_name'] ?? '-');
    final String branchName = TypeParser.asString(empData['branch']?['name'] ?? empData['branch_name'] ?? '-');
    final String status = TypeParser.asString(empData['status'] ?? 'aktif');

    return InkWell(
      onTap: () {
        if (empId != widget.employeeId) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EmployeeDetailScreen(employeeId: empId),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: empId == widget.employeeId ? AppColors.primary.withOpacity(0.5) : AppColors.border),
          boxShadow: empId == widget.employeeId
              ? [BoxShadow(color: AppColors.primary.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))]
              : null,
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryLight,
              backgroundImage: photo.startsWith('http') ? NetworkImage(photo) : null,
              child: !photo.startsWith('http')
                  ? Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'E',
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: empId == widget.employeeId ? FontWeight.bold : FontWeight.w600,
                      color: AppColors.slate800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'NIK: $nik • $posName • $branchName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: AppColors.slate500),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(status: status),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {bool isMono = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.slate400, size: 20),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: const TextStyle(color: AppColors.slate400, fontSize: 9, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  color: AppColors.slate800,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  fontFamily: isMono ? 'monospace' : null,
                ),
              ),
            ],
          ),
        )
      ],
    );
  }
}
