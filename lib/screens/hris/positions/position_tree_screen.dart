import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/position_service.dart';
import '../../../services/branch_service.dart';
import '../../../models/position.dart';
import '../../../models/branch.dart';
import '../../../constants/colors.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/custom_loader.dart';

class PositionTreeScreen extends StatefulWidget {
  const PositionTreeScreen({super.key});

  @override
  State<PositionTreeScreen> createState() => _PositionTreeScreenState();
}

class _PositionTreeScreenState extends State<PositionTreeScreen> {
  final PositionService _positionService = PositionService();
  final BranchService _branchService = BranchService();

  List<Position> _rootPositions = [];
  List<Position> _allFlatPositions = [];
  List<Branch> _branches = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPositions();
  }

  Future<void> _loadPositions() async {
    try {
      setState(() => _isLoading = true);
      final tree = await _positionService.getTree();
      final flat = await _positionService.getAll();
      final branchList = await _branchService.getAll();

      setState(() {
        _rootPositions = tree;
        _allFlatPositions = flat;
        _branches = branchList;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal memuat jabatan: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  Future<void> _showPositionFormDialog({Position? position}) async {
    final nameController = TextEditingController(text: position?.name ?? '');
    int? parentId = position?.parentId;
    int branchId = position?.branchId ?? 1;

    final formKey = GlobalKey<FormState>();

    // Remove current position from potential parent list to prevent cyclical loops
    final potentialParents = _allFlatPositions
        .where((p) => position == null || p.id != position.id)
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
                position == null ? 'Tambah Jabatan Baru' : 'Ubah Jabatan',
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
                      const Text('NAMA JABATAN',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: nameController,
                        style: const TextStyle(fontSize: 13),
                        decoration: _buildInputDecoration(
                            'Cth: Senior IT Developer, SPV HR'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Nama jabatan wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('CABANG PENEMPATAN',
                          style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.slate500)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        initialValue: branchId,
                        isExpanded: true,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.slate800),
                        decoration: _buildInputDecoration('Pilih Cabang'),
                        items: _branches
                            .map((b) => DropdownMenuItem<int>(
                                  value: b.id,
                                  child: Text(b.name,
                                      style: const TextStyle(fontSize: 13)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setStateDialog(() => branchId = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('ATASAN JABATAN (PARENT)',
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
                        decoration:
                            _buildInputDecoration('Pilih jabatan atasan'),
                        items: [
                          const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('Tidak Ada (Direktur/Paling Atas)',
                                  style: TextStyle(fontSize: 13))),
                          ...potentialParents.map((p) => DropdownMenuItem<int?>(
                                value: p.id,
                                child: Text('${p.name} (Lvl ${p.level})',
                                    style: const TextStyle(fontSize: 13)),
                              )),
                        ],
                        onChanged: (v) => setStateDialog(() => parentId = v),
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
                      'parentId': parentId,
                      'branchId': branchId,
                    };

                    try {
                      setState(() => _isLoading = true);
                      if (position == null) {
                        await _positionService.create(payload);
                      } else {
                        await _positionService.update(position.id, payload);
                      }
                      _loadPositions();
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

  Future<void> _deletePosition(int id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Jabatan?'),
        content: Text(
            'Apakah Anda yakin ingin menghapus jabatan "$name"? Karyawan dengan jabatan ini mungkin kehilangan data jabatan penempatannya.'),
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
        await _positionService.delete(id);
        _loadPositions();
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Gagal menghapus jabatan: $e'),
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
          'Hierarki Jabatan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPositions,
          )
        ],
      ),
      drawer: const AppDrawer(activeRoute: '/positions'),
      body: _isLoading
          ? const CustomLoader()
          : _rootPositions.isEmpty
              ? const Center(child: Text('Data jabatan kosong'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _rootPositions.length,
                  itemBuilder: (context, index) {
                    final position = _rootPositions[index];
                    return _buildPositionNodeWidget(position, canWrite);
                  },
                ),
      floatingActionButton: canWrite
          ? FloatingActionButton(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => _showPositionFormDialog(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildPositionNodeWidget(Position pos, bool canWrite,
      {double depth = 0}) {
    final hasChildren = pos.children.isNotEmpty;

    Color levelColor;
    switch (pos.level) {
      case 1:
        levelColor = AppColors.rose;
        break;
      case 2:
        levelColor = AppColors.amber;
        break;
      case 3:
        levelColor = AppColors.teal;
        break;
      default:
        levelColor = AppColors.primary;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Row layout representing position node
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
                  hasChildren
                      ? Icons.supervised_user_circle
                      : Icons.person_outline,
                  color: levelColor,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              pos.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.slate800),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: levelColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Lvl ${pos.level}',
                              style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: levelColor),
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Divisi: ${pos.division}',
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.slate400),
                      ),
                    ],
                  ),
                ),
                if (canWrite) ...[
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    onPressed: () => _showPositionFormDialog(position: pos),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.rose, size: 16),
                    onPressed: () => _deletePosition(pos.id, pos.name),
                  ),
                ]
              ],
            ),
          ),

          // Render child positions recursively
          if (hasChildren) ...[
            const SizedBox(height: 4),
            ...pos.children.map((child) =>
                _buildPositionNodeWidget(child, canWrite, depth: depth + 1)),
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
