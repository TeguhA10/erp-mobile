import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/user_service.dart';
import '../../../services/branch_service.dart';
import '../../../models/user.dart';
import '../../../models/branch.dart';
import '../../../constants/colors.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/custom_loader.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final UserService _userService = UserService();
  final BranchService _branchService = BranchService();

  List<User> _users = [];
  List<Branch> _branches = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      setState(() => _isLoading = true);
      final list = await _userService.getAll();
      final branchList = await _branchService.getAll();
      setState(() {
        _users = list;
        _branches = branchList;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal memuat data user: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  Future<void> _toggleUserStatus(User u, int currentUserId) async {
    if (u.id == currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Anda tidak dapat menonaktifkan akun Anda sendiri.'),
            backgroundColor: AppColors.rose),
      );
      return;
    }

    try {
      setState(() => _isLoading = true);
      await _userService.toggleActive(u.id, u.active);
      _loadData();
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal mengubah status: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  Future<void> _showUserFormDialog({User? account}) async {
    final nameController = TextEditingController(text: account?.name ?? '');
    final emailController = TextEditingController(text: account?.email ?? '');
    final passwordController = TextEditingController();
    String selectedRole = account?.roleId ?? 'staff_purchasing';
    int? selectedBranchId = account?.branchId;

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: Text(
                account == null ? 'Tambah User Baru' : 'Ubah User',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('NAMA LENGKAP',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: nameController,
                        style: const TextStyle(fontSize: 13),
                        decoration: _buildInputDecoration('Nama Lengkap'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Nama wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('ALAMAT EMAIL',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: emailController,
                        style: const TextStyle(fontSize: 13),
                        keyboardType: TextInputType.emailAddress,
                        decoration: _buildInputDecoration('email@example.com'),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty)
                            return 'Email wajib diisi';
                          if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                              .hasMatch(v.trim()))
                            return 'Format email tidak valid';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('ROLE / PERAN AKSES',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500)),
                      const SizedBox(height: 6),
                      Builder(
                        builder: (context) {
                          final List<Map<String, String>> roles = [
                            {'value': 'superadmin', 'label': 'Superadmin'},
                            {'value': 'admin_hrd', 'label': 'Admin HRD'},
                            {
                              'value': 'admin_purchasing',
                              'label': 'Admin Purchasing (Pusat)'
                            },
                            {'value': 'admin_cabang', 'label': 'Admin Cabang'},
                            {
                              'value': 'staff_purchasing',
                              'label': 'Staff Purchasing (Cabang)'
                            },
                            {'value': 'karyawan', 'label': 'Karyawan'},
                          ];
                          if (!roles.any((r) => r['value'] == selectedRole)) {
                            roles.add(
                                {'value': selectedRole, 'label': selectedRole});
                          }
                          return DropdownButtonFormField<String>(
                            initialValue: selectedRole,
                            isExpanded: true,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.slate800),
                            decoration: _buildInputDecoration('Pilih Role'),
                            items: roles.map((r) {
                              return DropdownMenuItem<String>(
                                value: r['value']!,
                                child: Text(r['label']!,
                                    style: const TextStyle(fontSize: 13)),
                              );
                            }).toList(),
                            onChanged: (v) {
                              if (v != null)
                                setStateDialog(() => selectedRole = v);
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('CABANG PENEMPATAN',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int?>(
                        initialValue: selectedBranchId,
                        isExpanded: true,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.slate800),
                        decoration: _buildInputDecoration('Pilih Cabang'),
                        items: [
                          const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('Tanpa Cabang (Pusat / Global)',
                                  style: TextStyle(fontSize: 13))),
                          ..._branches.map((b) => DropdownMenuItem<int?>(
                                value: b.id,
                                child: Text('${b.name} (${b.code})',
                                    style: const TextStyle(fontSize: 13)),
                              )),
                        ],
                        onChanged: (v) =>
                            setStateDialog(() => selectedBranchId = v),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        account == null
                            ? 'PASSWORD AKUN'
                            : 'PASSWORD AKUN (KOSONGKAN JIKA TIDAK DIUBAH)',
                        style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: AppColors.slate500),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: passwordController,
                        obscureText: true,
                        style: const TextStyle(fontSize: 13),
                        decoration: _buildInputDecoration('••••••••'),
                        validator: (v) {
                          if (account == null && (v == null || v.isEmpty))
                            return 'Password wajib diisi';
                          if (v != null && v.isNotEmpty && v.length < 6)
                            return 'Password minimal 6 karakter';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(context);

                    final payload = {
                      'name': nameController.text.trim(),
                      'email': emailController.text.trim(),
                      'roleId': selectedRole,
                      'branchId': selectedBranchId,
                      'password': passwordController.text.isNotEmpty
                          ? passwordController.text
                          : null,
                    };

                    try {
                      setState(() => _isLoading = true);
                      if (account == null) {
                        await _userService.create(payload);
                      } else {
                        await _userService.update(account.id, payload);
                      }
                      _loadData();
                    } catch (e) {
                      if (mounted) {
                        setState(() => _isLoading = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Gagal menyimpan user: $e'),
                              backgroundColor: AppColors.rose),
                        );
                      }
                    }
                  },
                  child: const Text('Simpan'),
                )
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentUserId = authProvider.user?.id ?? 0;

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Manajemen User ERP',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          )
        ],
      ),
      drawer: const AppDrawer(activeRoute: '/users'),
      body: _isLoading
          ? const CustomLoader()
          : _users.isEmpty
              ? const Center(child: Text('Data user kosong'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _users.length,
                  itemBuilder: (context, index) {
                    final u = _users[index];
                    final branch =
                        _branches.where((b) => b.id == u.branchId).firstOrNull;
                    final branchText = branch != null
                        ? '${branch.name} (${branch.code})'
                        : 'Pusat (Global)';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.primaryLight,
                          child: Text(
                            u.name.isNotEmpty ? u.name[0].toUpperCase() : 'U',
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 18),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                u.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColors.slate800),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(
                                status: u.active ? 'active' : 'inactive'),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u.email,
                                  style: const TextStyle(
                                      fontSize: 11, color: AppColors.slate500)),
                              const SizedBox(height: 2),
                              Text('Cabang: $branchText',
                                  style: const TextStyle(
                                      fontSize: 11, color: AppColors.slate500)),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primaryLight.withOpacity(0.4),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  u.roleId.replaceAll('_', ' ').toUpperCase(),
                                  style: const TextStyle(
                                      fontSize: 9,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold),
                                ),
                              )
                            ],
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () => _showUserFormDialog(account: u),
                            ),
                            Switch(
                              value: u.active,
                              activeThumbColor: AppColors.teal,
                              inactiveTrackColor: AppColors.roseLight,
                              onChanged: u.id == currentUserId
                                  ? null
                                  : (val) =>
                                      _toggleUserStatus(u, currentUserId),
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showUserFormDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.slate300, fontSize: 12),
      filled: true,
      fillColor: AppColors.slate50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.slate200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.slate200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorStyle: const TextStyle(fontSize: 10),
    );
  }
}
