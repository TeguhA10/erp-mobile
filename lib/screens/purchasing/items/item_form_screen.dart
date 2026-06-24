import 'package:flutter/material.dart';
import '../../../services/item_service.dart';
import '../../../services/vendor_service.dart';
import '../../../models/item.dart';
import '../../../models/vendor.dart';
import '../../../constants/colors.dart';
import '../../../widgets/custom_loader.dart';

class ItemFormScreen extends StatefulWidget {
  final Item? item;

  const ItemFormScreen({super.key, this.item});

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final ItemService _itemService = ItemService();
  final VendorService _vendorService = VendorService();

  final _formKey = GlobalKey<FormState>();

  // Text Controllers
  final _nameController = TextEditingController();
  final _skuController = TextEditingController();
  final _unitController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();

  // Dropdown Selections
  int? _selectedVendorId;
  String _selectedCategory = 'General';
  bool _isActive = true;

  // Lookup data
  List<Vendor> _vendors = [];

  bool _isLoading = true;
  bool _isSubmitting = false;

  bool get isEditMode => widget.item != null;

  @override
  void initState() {
    super.initState();
    _loadLookups();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadLookups() async {
    try {
      final listRes = await _vendorService.getAll();
      setState(() {
        _vendors = listRes['data'] as List<Vendor>;

        if (isEditMode) {
          final it = widget.item!;
          _nameController.text = it.name;
          _skuController.text = it.sku;
          _unitController.text = it.unit;
          _priceController.text = it.lastPrice.toString();
          _descriptionController.text = it.description;
          _selectedCategory = it.category;
          _selectedVendorId = it.defaultVendorId;
          _isActive = it.active;
        } else {
          _unitController.text = 'pcs';
        }

        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal memuat vendor: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final payload = {
      'sku': _skuController.text.trim().toUpperCase(),
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'category': _selectedCategory,
      'unit': _unitController.text.trim(),
      'defaultVendorId': _selectedVendorId,
      'lastPrice': double.tryParse(_priceController.text.trim()) ?? 0.0,
      'active': _isActive,
    };

    try {
      if (isEditMode) {
        await _itemService.update(widget.item!.id, payload);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Barang berhasil diperbarui'),
                backgroundColor: AppColors.teal),
          );
          Navigator.pop(context, true);
        }
      } else {
        await _itemService.create(payload);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Barang berhasil ditambahkan'),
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
              content: Text('Gagal menyimpan: $e'),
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
          isEditMode ? 'Ubah Barang' : 'Tambah Barang',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
      ),
      body: _isLoading
          ? const CustomLoader()
          : SingleChildScrollView(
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
                        _buildLabel('SKU / KODE BARANG'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _skuController,
                          style: const TextStyle(fontSize: 13),
                          textCapitalization: TextCapitalization.characters,
                          decoration: _buildInputDecoration(
                              'Cth: KERTAS-A4, MOUSE-LOGI'),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'SKU wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('NAMA BARANG'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nameController,
                          style: const TextStyle(fontSize: 13),
                          decoration:
                              _buildInputDecoration('Cth: Kertas HVS A4 80gr'),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Nama barang wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // Category & Unit
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('KATEGORI'),
                                  const SizedBox(height: 6),
                                  Builder(
                                    builder: (context) {
                                      final List<String> categories = [
                                        'ATK',
                                        'Elektronik',
                                        'Furnitur',
                                        'Kebersihan',
                                        'Konsumsi',
                                        'Spare Part',
                                        'Promosi',
                                        'Kesehatan',
                                        'Office',
                                        'IT',
                                        'Marketing',
                                        'General',
                                      ];
                                      if (!categories
                                          .contains(_selectedCategory)) {
                                        categories.add(_selectedCategory);
                                      }
                                      return DropdownButtonFormField<String>(
                                        initialValue: _selectedCategory,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.slate800),
                                        decoration:
                                            _buildInputDecoration('Pilih'),
                                        items: categories.map((cat) {
                                          return DropdownMenuItem<String>(
                                            value: cat,
                                            child: Text(cat,
                                                style: const TextStyle(
                                                    fontSize: 13)),
                                          );
                                        }).toList(),
                                        onChanged: (v) {
                                          if (v != null)
                                            setState(
                                                () => _selectedCategory = v);
                                        },
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('SATUAN UNIT'),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _unitController,
                                    style: const TextStyle(fontSize: 13),
                                    decoration: _buildInputDecoration(
                                        'Cth: pcs, rim, box'),
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                            ? 'Satuan wajib diisi'
                                            : null,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('HARGA ACUAN TERAKHIR (RP)'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _priceController,
                          style: const TextStyle(fontSize: 13),
                          keyboardType: TextInputType.number,
                          decoration: _buildInputDecoration('Cth: 75000'),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty)
                              return 'Harga wajib diisi';
                            if (double.tryParse(v.trim()) == null)
                              return 'Harus berupa angka';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('DEFAULT VENDOR SUPPLIER'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<int?>(
                          initialValue: _selectedVendorId,
                          isExpanded: true,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.slate800),
                          decoration:
                              _buildInputDecoration('Pilih default vendor'),
                          items: _vendors
                              .map((v) => DropdownMenuItem<int?>(
                                    value: v.id,
                                    child: Text('${v.name} (${v.code})',
                                        style: const TextStyle(fontSize: 13)),
                                  ))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedVendorId = v),
                          validator: (v) =>
                              v == null ? 'Vendor wajib dipilih' : null,
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('DESKRIPSI BARANG'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 2,
                          style: const TextStyle(fontSize: 13),
                          decoration: _buildInputDecoration(
                              'Spesifikasi barang (opsional)...'),
                        ),
                        const SizedBox(height: 16),

                        if (isEditMode) ...[
                          Row(
                            children: [
                              Checkbox(
                                value: _isActive,
                                onChanged: (val) =>
                                    setState(() => _isActive = val ?? true),
                              ),
                              const Text('Status Aktif',
                                  style: TextStyle(fontSize: 13)),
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
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _isSubmitting ? null : _saveForm,
                            child: _isSubmitting
                                ? const CustomLoader(
                                    size: 20, color: Colors.white)
                                : const Text('Simpan Data Barang',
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
