import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/branch_service.dart';
import '../../../models/branch.dart';
import '../../../constants/colors.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/custom_loader.dart';

class BranchTreeScreen extends StatefulWidget {
  const BranchTreeScreen({super.key});

  @override
  State<BranchTreeScreen> createState() => _BranchTreeScreenState();
}

class _BranchTreeScreenState extends State<BranchTreeScreen> {
  final BranchService _branchService = BranchService();

  List<Branch> _rootBranches = [];
  List<Branch> _allFlatBranches = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBranches();
  }

  Future<void> _loadBranches() async {
    try {
      setState(() => _isLoading = true);
      final tree = await _branchService.getTree();
      final flat = await _branchService.getAll();
      setState(() {
        _rootBranches = tree;
        _allFlatBranches = flat;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal memuat cabang: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  Future<void> _showBranchFormDialog({Branch? branch}) async {
    final nameController = TextEditingController(text: branch?.name ?? '');
    final codeController = TextEditingController(text: branch?.code ?? '');
    final addressController =
        TextEditingController(text: branch?.address ?? '');
    int? parentId = branch?.parentId;
    bool isActive = branch?.isActive ?? true;

    final formKey = GlobalKey<FormState>();

    // Remove current branch from potential parent options to prevent cyclical reference
    final potentialParents = _allFlatBranches
        .where((b) => branch == null || b.id != branch.id)
        .toList();

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: Text(
                branch == null ? 'Tambah Cabang Baru' : 'Ubah Cabang',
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
                      const Text('KODE CABANG',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: codeController,
                        style: const TextStyle(fontSize: 13),
                        textCapitalization: TextCapitalization.characters,
                        decoration: _buildInputDecoration('Cth: HO, BDG, JKT'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Kode wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('NAMA CABANG',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: nameController,
                        style: const TextStyle(fontSize: 13),
                        decoration: _buildInputDecoration('Cth: Kantor Pusat'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Nama wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('ALAMAT CABANG',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: addressController,
                        style: const TextStyle(fontSize: 13),
                        decoration: _buildInputDecoration('Alamat jalan...'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Alamat wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('CABANG INDUK (PARENT)',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int?>(
                        initialValue: parentId,
                        isExpanded: true,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.slate800),
                        decoration: _buildInputDecoration('Pilih cabang induk'),
                        items: [
                          const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('Tidak Ada (Root Cabang)',
                                  style: TextStyle(fontSize: 13))),
                          ...potentialParents.map((b) => DropdownMenuItem<int?>(
                                value: b.id,
                                child: Text('${b.name} (${b.code})',
                                    style: const TextStyle(fontSize: 13)),
                              )),
                        ],
                        onChanged: (v) => setStateDialog(() => parentId = v),
                      ),
                      const SizedBox(height: 12),
                      if (branch != null) ...[
                        Row(
                          children: [
                            Checkbox(
                              value: isActive,
                              onChanged: (v) =>
                                  setStateDialog(() => isActive = v ?? true),
                            ),
                            const Text('Status Aktif',
                                style: TextStyle(fontSize: 13)),
                          ],
                        )
                      ]
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(context);

                    final payload = {
                      'name': nameController.text.trim(),
                      'code': codeController.text.trim().toUpperCase(),
                      'address': addressController.text.trim(),
                      'parentId': parentId,
                      'isActive': isActive,
                    };

                    try {
                      setState(() => _isLoading = true);
                      if (branch == null) {
                        await _branchService.create(payload);
                      } else {
                        await _branchService.update(branch.id, payload);
                      }
                      _loadBranches();
                    } catch (e) {
                      if (mounted) {
                        setState(() => _isLoading = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Gagal menyimpan: $e'),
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

  Future<void> _deleteBranch(int id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Cabang?'),
        content: Text(
            'Apakah Anda yakin ingin menghapus cabang "$name"? Semua sub-cabang terkait akan kehilangan cabang induknya.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.rose, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        setState(() => _isLoading = true);
        await _branchService.delete(id);
        _loadBranches();
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Gagal menghapus cabang: $e'),
                backgroundColor: AppColors.rose),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    final bool canWrite =
        user != null && (user.isSuperadmin || user.isAdminHrd);

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Hierarki Cabang',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadBranches,
          )
        ],
      ),
      drawer: const AppDrawer(activeRoute: '/branches'),
      body: _isLoading
          ? const CustomLoader()
          : _rootBranches.isEmpty
              ? const Center(child: Text('Data cabang kosong'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _rootBranches.length,
                  itemBuilder: (context, index) {
                    final branch = _rootBranches[index];
                    return _buildBranchNodeWidget(branch, canWrite);
                  },
                ),
      floatingActionButton: canWrite
          ? FloatingActionButton(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => _showBranchFormDialog(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildBranchNodeWidget(Branch branch, bool canWrite,
      {double depth = 0}) {
    final hasChildren = branch.children.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Row layout representing branch node
          Container(
            padding: EdgeInsets.only(
                left: 8 + (depth * 20), right: 8, top: 4, bottom: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(
                  hasChildren ? Icons.business : Icons.store_outlined,
                  color: hasChildren ? AppColors.primary : AppColors.slate400,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            branch.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppColors.slate800),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: AppColors.slate100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              branch.code,
                              style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.slate500),
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        branch.address,
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.slate400),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (canWrite) ...[
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    onPressed: () => _showBranchFormDialog(branch: branch),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.rose, size: 16),
                    onPressed: () => _deleteBranch(branch.id, branch.name),
                  ),
                ]
              ],
            ),
          ),

          // Render child branches recursively
          if (hasChildren) ...[
            const SizedBox(height: 4),
            ...branch.children.map((child) =>
                _buildBranchNodeWidget(child, canWrite, depth: depth + 1)),
          ]
        ],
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
