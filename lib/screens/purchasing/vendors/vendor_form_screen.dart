import 'package:flutter/material.dart';
import '../../../services/vendor_service.dart';
import '../../../models/vendor.dart';
import '../../../constants/colors.dart';
import '../../../widgets/custom_loader.dart';

class VendorFormScreen extends StatefulWidget {
  final Vendor? vendor;

  const VendorFormScreen({super.key, this.vendor});

  @override
  State<VendorFormScreen> createState() => _VendorFormScreenState();
}

class _VendorFormScreenState extends State<VendorFormScreen> {
  final VendorService _vendorService = VendorService();
  final _formKey = GlobalKey<FormState>();

  // Text Controllers
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _contactPersonController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _npwpController = TextEditingController();
  final _paymentTermsController = TextEditingController();

  bool _isActive = true;
  bool _isSubmitting = false;

  bool get isEditMode => widget.vendor != null;

  @override
  void initState() {
    super.initState();
    _initForm();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _contactPersonController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _npwpController.dispose();
    _paymentTermsController.dispose();
    super.dispose();
  }

  void _initForm() {
    if (isEditMode) {
      final v = widget.vendor!;
      _nameController.text = v.name;
      _codeController.text = v.code;
      _emailController.text = v.email;
      _addressController.text = v.address;
      _npwpController.text = v.npwp;
      _paymentTermsController.text = v.paymentTermDays.toString();
      _isActive = v.active;

      // Extract contact person & phone (matching React parsing)
      if (v.contact.isNotEmpty) {
        final regExp = RegExp(r'(.*?)\s*\((.*?)\)');
        final match = regExp.firstMatch(v.contact);
        if (match != null) {
          _contactPersonController.text = match.group(1)!.trim();
          _phoneController.text = match.group(2)!.trim();
        } else {
          _contactPersonController.text = v.contact;
          _phoneController.text = '';
        }
      }
    } else {
      _paymentTermsController.text = '30';
    }
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    // Format contact back into Name (Phone) matching backend expectations
    final contactPerson = _contactPersonController.text.trim();
    final phone = _phoneController.text.trim();
    final combinedContact = phone.isNotEmpty ? '$contactPerson ($phone)' : contactPerson;

    final payload = {
      'name': _nameController.text.trim(),
      'code': _codeController.text.trim().toUpperCase(),
      'contact': combinedContact,
      'email': _emailController.text.trim(),
      'address': _addressController.text.trim(),
      'npwp': _npwpController.text.trim(),
      'paymentTermDays': int.tryParse(_paymentTermsController.text.trim()) ?? 30,
      'active': _isActive,
    };

    try {
      if (isEditMode) {
        await _vendorService.update(widget.vendor!.id, payload);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Vendor berhasil diperbarui'), backgroundColor: AppColors.teal),
          );
          Navigator.pop(context, true);
        }
      } else {
        await _vendorService.create(payload);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Vendor berhasil ditambahkan'), backgroundColor: AppColors.teal),
          );
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: AppColors.rose),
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
          isEditMode ? 'Ubah Vendor' : 'Tambah Vendor',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.border, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildLabel('KODE VENDOR (SKU VENDOR)'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _codeController,
                    style: const TextStyle(fontSize: 13),
                    textCapitalization: TextCapitalization.characters,
                    decoration: _buildInputDecoration('Cth: INDOFOOD, UNILEVER'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Kode vendor wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('NAMA VENDOR SUPPLIER'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    style: const TextStyle(fontSize: 13),
                    decoration: _buildInputDecoration('Cth: PT. Indofood CBP Sukses Makmur'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Nama vendor wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('NAMA CONTACT PERSON'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _contactPersonController,
                              style: const TextStyle(fontSize: 13),
                              decoration: _buildInputDecoration('Cth: Budi'),
                              validator: (v) => v == null || v.trim().isEmpty ? 'Nama CP wajib diisi' : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('TELEPON CP'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              style: const TextStyle(fontSize: 13),
                              decoration: _buildInputDecoration('Cth: 0812345'),
                              validator: (v) => v == null || v.trim().isEmpty ? 'Telepon wajib diisi' : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('EMAIL RESMI VENDOR'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _emailController,
                    style: const TextStyle(fontSize: 13),
                    keyboardType: TextInputType.emailAddress,
                    decoration: _buildInputDecoration('Cth: sales@vendor.co.id'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
                      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v.trim())) return 'Format email tidak valid';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('NPWP PERUSAHAAN'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _npwpController,
                    style: const TextStyle(fontSize: 13),
                    decoration: _buildInputDecoration('Cth: 01.234.567.8-091.000'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'NPWP wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('TERMIN PEMBAYARAN (TOP - HARI)'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _paymentTermsController,
                    style: const TextStyle(fontSize: 13),
                    keyboardType: TextInputType.number,
                    decoration: _buildInputDecoration('Cth: 30'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'TOP wajib diisi';
                      if (int.tryParse(v.trim()) == null) return 'Harus angka integer';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('ALAMAT KANTOR VENDOR'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _addressController,
                    maxLines: 2,
                    style: const TextStyle(fontSize: 13),
                    decoration: _buildInputDecoration('Alamat lengkap kantor...'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Alamat wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),

                  if (isEditMode) ...[
                    Row(
                      children: [
                        Checkbox(
                          value: _isActive,
                          onChanged: (val) => setState(() => _isActive = val ?? true),
                        ),
                        const Text('Status Aktif', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isSubmitting ? null : _saveForm,
                      child: _isSubmitting
                          ? const CustomLoader(size: 20, color: Colors.white)
                          : const Text('Simpan Data Vendor', style: TextStyle(fontWeight: FontWeight.bold)),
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
