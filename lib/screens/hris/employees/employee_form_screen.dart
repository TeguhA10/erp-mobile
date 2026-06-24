import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/employee_service.dart';
import '../../../services/branch_service.dart';
import '../../../services/position_service.dart';
import '../../../services/user_service.dart';
import '../../../models/employee.dart';
import '../../../models/branch.dart';
import '../../../models/position.dart';
import '../../../models/user.dart';
import '../../../constants/colors.dart';
import '../../../widgets/custom_loader.dart';

class EmployeeFormScreen extends StatefulWidget {
  final Employee? employee;

  const EmployeeFormScreen({super.key, this.employee});

  @override
  State<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends State<EmployeeFormScreen> {
  final EmployeeService _employeeService = EmployeeService();
  final BranchService _branchService = BranchService();
  final PositionService _positionService = PositionService();
  final UserService _userService = UserService();

  final _formKey = GlobalKey<FormState>();

  // Text Controllers
  final _nameController = TextEditingController();
  final _nikController = TextEditingController();
  final _addressController = TextEditingController();
  final _joinDateController = TextEditingController();
  final _contractStartDateController = TextEditingController();
  final _contractEndDateController = TextEditingController();

  // Dropdown Selections
  int? _selectedUserId;
  int? _selectedBranchId;
  int? _selectedPositionId;
  String _selectedStatus = 'aktif';

  // Lookups data lists
  List<User> _users = [];
  List<Branch> _branches = [];
  List<Position> _positions = [];

  bool _isLoading = true;
  bool _isSubmitting = false;

  bool get isEditMode => widget.employee != null;

  @override
  void initState() {
    super.initState();
    _loadLookupData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nikController.dispose();
    _addressController.dispose();
    _joinDateController.dispose();
    _contractStartDateController.dispose();
    _contractEndDateController.dispose();
    super.dispose();
  }

  Future<void> _loadLookupData() async {
    try {
      final results = await Future.wait([
        _userService.getAll(),
        _branchService.getAll(),
        _positionService.getAll(),
      ]);

      setState(() {
        _users = results[0] as List<User>;
        _branches = results[1] as List<Branch>;
        _positions = results[2] as List<Position>;

        if (isEditMode) {
          final emp = widget.employee!;
          _nameController.text = emp.name;
          _nikController.text = emp.nomorIndukKaryawan;
          _addressController.text = emp.alamat;

          _joinDateController.text = emp.tanggalGabung?.split('T')[0] ?? '';
          _contractStartDateController.text =
              emp.contractStart?.split('T')[0] ?? '';
          _contractEndDateController.text =
              emp.contractEnd?.split('T')[0] ?? '';

          _selectedUserId = emp.userId;
          _selectedBranchId = emp.branchId;
          _selectedPositionId = emp.positionId;
          _selectedStatus = emp.status.toLowerCase();
        } else {
          // Defaults for new employee
          _joinDateController.text =
              DateTime.now().toIso8601String().split('T')[0];
          _contractStartDateController.text =
              DateTime.now().toIso8601String().split('T')[0];
        }

        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal memuat data referensi form: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  Future<void> _selectDate(TextEditingController controller) async {
    DateTime initialDate = DateTime.now();
    if (controller.text.isNotEmpty) {
      try {
        initialDate = DateTime.parse(controller.text);
      } catch (e) {
        // ignore
      }
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final payload = {
      'name': _nameController.text.trim(),
      'nama_lengkap': _nameController.text.trim(),
      'nomor_induk_karyawan': _nikController.text.trim(),
      'alamat': _addressController.text.trim(),
      'userId': _selectedUserId,
      'branchId': _selectedBranchId,
      'positionId': _selectedPositionId,
      'tanggal_gabung': _joinDateController.text,
      'tanggal_mulai_kontrak': _contractStartDateController.text,
      'tanggal_akhir_kontrak': _contractEndDateController.text.isEmpty
          ? null
          : _contractEndDateController.text,
      'status': _selectedStatus,
    };

    try {
      if (isEditMode) {
        await _employeeService.update(widget.employee!.id, payload);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Karyawan berhasil diperbarui'),
                backgroundColor: AppColors.teal),
          );
          Navigator.pop(context, true);
        }
      } else {
        await _employeeService.create(payload);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Karyawan berhasil ditambahkan'),
                backgroundColor: AppColors.teal),
          );
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal menyimpan data: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: Text(
          isEditMode ? 'Ubah Karyawan' : 'Tambah Karyawan',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
      ),
      body: _isLoading
          ? const CustomLoader()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppColors.border, width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // NIK & Full name
                        _buildLabel('NOMOR INDUK KARYAWAN (NIK)'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nikController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(fontSize: 13),
                          decoration: _buildInputDecoration('Cth: 20261002'),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'NIK wajib diisi'
                                  : null,
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('NAMA LENGKAP'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nameController,
                          style: const TextStyle(fontSize: 13),
                          decoration:
                              _buildInputDecoration('Cth: Teguh Afandi'),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Nama lengkap wajib diisi'
                                  : null,
                        ),
                        const SizedBox(height: 16),

                        // Linked user account
                        _buildLabel('AKUN PENGGUNA TERKAIT'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<int?>(
                          initialValue: _selectedUserId,
                          isExpanded: true,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.slate800),
                          decoration: _buildInputDecoration('Pilih akun user'),
                          items: [
                            const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('Tanpa Akun (Unlinked)',
                                    style: TextStyle(fontSize: 13))),
                            ..._users.map((u) => DropdownMenuItem<int?>(
                                  value: u.id,
                                  child: Text('${u.name} (${u.email})',
                                      style: const TextStyle(fontSize: 13)),
                                )),
                          ],
                          onChanged: (val) =>
                              setState(() => _selectedUserId = val),
                          validator: (value) => value == null
                              ? 'Silakan pilih user terkait'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // Branch & Position
                        _buildLabel('CABANG PENEMPATAN'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<int?>(
                          initialValue: _selectedBranchId,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.slate800),
                          decoration: _buildInputDecoration('Pilih cabang'),
                          items: _branches
                              .map((b) => DropdownMenuItem<int?>(
                                    value: b.id,
                                    child: Text('${b.name} (${b.code})',
                                        style: const TextStyle(fontSize: 13)),
                                  ))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedBranchId = val),
                          validator: (value) =>
                              value == null ? 'Cabang wajib dipilih' : null,
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('JABATAN (POSITION)'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<int?>(
                          initialValue: _selectedPositionId,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.slate800),
                          decoration: _buildInputDecoration('Pilih jabatan'),
                          items: _positions
                              .map((p) => DropdownMenuItem<int?>(
                                    value: p.id,
                                    child: Text('${p.name} (Lvl ${p.level})',
                                        style: const TextStyle(fontSize: 13)),
                                  ))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedPositionId = val),
                          validator: (value) =>
                              value == null ? 'Jabatan wajib dipilih' : null,
                        ),
                        const SizedBox(height: 16),

                        // Alamat
                        _buildLabel('ALAMAT / TELEPON'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _addressController,
                          maxLines: 2,
                          style: const TextStyle(fontSize: 13),
                          decoration: _buildInputDecoration(
                              'Alamat tinggal atau nomor HP...'),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Alamat wajib diisi'
                                  : null,
                        ),
                        const SizedBox(height: 16),

                        // Dates Section
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('TANGGAL GABUNG'),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _joinDateController,
                                    readOnly: true,
                                    style: const TextStyle(fontSize: 13),
                                    decoration:
                                        _buildInputDecoration('Pilih tanggal')
                                            .copyWith(
                                      suffixIcon: const Icon(
                                          Icons.calendar_today,
                                          size: 16),
                                    ),
                                    onTap: () =>
                                        _selectDate(_joinDateController),
                                    validator: (value) =>
                                        value == null || value.isEmpty
                                            ? 'Wajib diisi'
                                            : null,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('MULAI KONTRAK'),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _contractStartDateController,
                                    readOnly: true,
                                    style: const TextStyle(fontSize: 13),
                                    decoration:
                                        _buildInputDecoration('Pilih tanggal')
                                            .copyWith(
                                      suffixIcon: const Icon(
                                          Icons.calendar_today,
                                          size: 16),
                                    ),
                                    onTap: () => _selectDate(
                                        _contractStartDateController),
                                    validator: (value) =>
                                        value == null || value.isEmpty
                                            ? 'Wajib diisi'
                                            : null,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('AKHIR KONTRAK (KOSONGKAN JIKA TETAP)'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _contractEndDateController,
                          readOnly: true,
                          style: const TextStyle(fontSize: 13),
                          decoration:
                              _buildInputDecoration('Pilih tanggal').copyWith(
                            suffixIcon:
                                const Icon(Icons.calendar_today, size: 16),
                          ),
                          onTap: () => _selectDate(_contractEndDateController),
                        ),
                        const SizedBox(height: 16),

                        // Status dropdown
                        _buildLabel('STATUS KEAKTIFAN'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedStatus,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.slate800),
                          decoration: _buildInputDecoration('Pilih status'),
                          items: const [
                            DropdownMenuItem(
                                value: 'aktif',
                                child: Text('Aktif',
                                    style: TextStyle(fontSize: 13))),
                            DropdownMenuItem(
                                value: 'nonaktif',
                                child: Text('Nonaktif',
                                    style: TextStyle(fontSize: 13))),
                          ],
                          onChanged: (val) {
                            if (val != null)
                              setState(() => _selectedStatus = val);
                          },
                        ),
                        const SizedBox(height: 32),

                        // Save Button
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _isSubmitting ? null : _saveForm,
                            child: _isSubmitting
                                ? const CustomLoader(
                                    size: 20, color: Colors.white)
                                : const Text('Simpan Data Karyawan',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.slate500,
        fontSize: 9,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.8,
      ),
    );
  }

  InputDecoration _buildInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.slate300, fontSize: 13),
      filled: true,
      fillColor: AppColors.slate50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.slate200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.slate200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorStyle: const TextStyle(fontSize: 11),
    );
  }
}
