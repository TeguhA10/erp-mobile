import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/purchase_order_service.dart';
import '../../../services/branch_service.dart';
import '../../../services/vendor_service.dart';
import '../../../services/item_service.dart';
import '../../../models/purchase_order.dart';
import '../../../models/branch.dart';
import '../../../models/vendor.dart';
import '../../../models/item.dart';
import '../../../constants/colors.dart';
import '../../../widgets/custom_loader.dart';

class PurchaseOrderFormScreen extends StatefulWidget {
  final PurchaseOrder? purchaseOrder;

  const PurchaseOrderFormScreen({super.key, this.purchaseOrder});

  @override
  State<PurchaseOrderFormScreen> createState() =>
      _PurchaseOrderFormScreenState();
}

class _PurchaseOrderFormScreenState extends State<PurchaseOrderFormScreen> {
  final PurchaseOrderService _poService = PurchaseOrderService();
  final BranchService _branchService = BranchService();
  final VendorService _vendorService = VendorService();
  final ItemService _itemService = ItemService();

  final _formKey = GlobalKey<FormState>();

  // Form Fields
  int? _selectedBranchId;
  int? _selectedVendorId;
  final _poDateController = TextEditingController();
  final _requiredDateController = TextEditingController();
  final _notesController = TextEditingController();

  // Dynamic Item rows
  // Each row maps: { 'itemId': int?, 'qtyController': TextEditingController, 'priceController': TextEditingController, 'notesController': TextEditingController }
  final List<Map<String, dynamic>> _itemRows = [];

  // Lookups data
  List<Branch> _branches = [];
  List<Vendor> _vendors = [];
  List<Item> _catalogItems = [];

  bool _isLoading = true;
  bool _isSubmitting = false;

  bool get isEditMode => widget.purchaseOrder != null;

  @override
  void initState() {
    super.initState();
    _loadFormData();
  }

  @override
  void dispose() {
    _poDateController.dispose();
    _requiredDateController.dispose();
    _notesController.dispose();
    for (var row in _itemRows) {
      row['qtyController'].dispose();
      row['priceController'].dispose();
      row['notesController'].dispose();
    }
    super.dispose();
  }

  Future<void> _loadFormData() async {
    try {
      final results = await Future.wait([
        _branchService.getAll(),
        _vendorService.getAll(),
        _itemService.getAll(limit: 1000), // load items catalog
      ]);

      setState(() {
        _branches = results[0] as List<Branch>;
        _vendors = (results[1] as Map<String, dynamic>)['data'] as List<Vendor>;
        _catalogItems =
            (results[2] as Map<String, dynamic>)['data'] as List<Item>;

        if (isEditMode) {
          final po = widget.purchaseOrder!;
          _selectedBranchId = po.branchId;
          _selectedVendorId = po.vendorId;
          _poDateController.text = po.createdAt.split('T')[0];
          _notesController.text = po.catatan;

          // Load items rows
          for (var item in po.items) {
            final qtyCtrl = TextEditingController(text: item.qty.toString());
            final priceCtrl =
                TextEditingController(text: item.price.toString());
            final noteCtrl = TextEditingController(); // optional

            qtyCtrl.addListener(_updateTotalAmount);
            priceCtrl.addListener(_updateTotalAmount);

            _itemRows.add({
              'itemId': item.itemId,
              'qtyController': qtyCtrl,
              'priceController': priceCtrl,
              'notesController': noteCtrl,
            });
          }
        } else {
          _poDateController.text =
              DateFormat('yyyy-MM-dd').format(DateTime.now());
          // Start with one blank row
          _addItemRow();
        }

        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal memuat form: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  void _addItemRow() {
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController(text: '0');
    final noteCtrl = TextEditingController();

    qtyCtrl.addListener(_updateTotalAmount);
    priceCtrl.addListener(_updateTotalAmount);

    setState(() {
      _itemRows.add({
        'itemId': null,
        'qtyController': qtyCtrl,
        'priceController': priceCtrl,
        'notesController': noteCtrl,
      });
    });
  }

  void _removeItemRow(int index) {
    if (_itemRows.length == 1 && !isEditMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('PO minimal harus memiliki 1 item barang.'),
            backgroundColor: AppColors.rose),
      );
      return;
    }

    setState(() {
      final row = _itemRows.removeAt(index);
      row['qtyController'].dispose();
      row['priceController'].dispose();
      row['notesController'].dispose();
    });
  }

  void _updateTotalAmount() {
    setState(() {}); // trigger rebuild to recalculate totals live
  }

  double _calculateTotalAmount() {
    double total = 0.0;
    for (var row in _itemRows) {
      final qty = double.tryParse(row['qtyController'].text) ?? 0.0;
      final price = double.tryParse(row['priceController'].text) ?? 0.0;
      total += qty * price;
    }
    return total;
  }

  String _formatRupiah(double val) {
    final format =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return format.format(val);
  }

  Future<void> _selectDate(TextEditingController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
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

    // Check if at least 1 item row exists
    if (_itemRows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Rincian items tidak boleh kosong'),
            backgroundColor: AppColors.rose),
      );
      return;
    }

    // Verify all rows have selected items
    for (var row in _itemRows) {
      if (row['itemId'] == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Silakan pilih barang untuk semua baris item rincian.'),
              backgroundColor: AppColors.rose),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    // Map rows to API structure
    final itemsList = _itemRows
        .map((row) => {
              'itemId': row['itemId'],
              'qty': double.parse(row['qtyController'].text),
              'price': double.parse(row['priceController'].text),
              'notes': row['notesController'].text,
            })
        .toList();

    final payload = {
      'branchId': _selectedBranchId,
      'vendorId': _selectedVendorId,
      'tanggal_po': _poDateController.text,
      'tanggal_dibutuhkan': _requiredDateController.text.isNotEmpty
          ? _requiredDateController.text
          : null,
      'catatan': _notesController.text.trim(),
      'items': itemsList,
    };

    try {
      if (isEditMode) {
        await _poService.update(widget.purchaseOrder!.id, payload);
      } else {
        await _poService.create(payload);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Purchase Order berhasil disimpan'),
              backgroundColor: AppColors.teal),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal menyimpan Purchase Order: $e'),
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
          isEditMode ? 'Ubah Rincian PO' : 'Buat Purchase Order',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
      ),
      body: _isLoading
          ? const CustomLoader()
          : Form(
              key: _formKey,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. PO Header details (only editable if creating new PO)
                          if (!isEditMode) ...[
                            _buildSectionTitle('INFORMASI HEADER PO'),
                            Card(
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: const BorderSide(
                                      color: AppColors.border)),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('CABANG PEMINTA'),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<int?>(
                                      initialValue: _selectedBranchId,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.slate800),
                                      decoration: _buildInputDecoration(
                                          'Pilih cabang pembuat PO'),
                                      items: _branches
                                          .map((b) => DropdownMenuItem<int?>(
                                                value: b.id,
                                                child: Text(b.name,
                                                    style: const TextStyle(
                                                        fontSize: 13)),
                                              ))
                                          .toList(),
                                      onChanged: (val) => setState(
                                          () => _selectedBranchId = val),
                                      validator: (v) => v == null
                                          ? 'Cabang wajib dipilih'
                                          : null,
                                    ),
                                    const SizedBox(height: 12),
                                    _buildLabel('VENDOR SUPPLIER'),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<int?>(
                                      initialValue: _selectedVendorId,
                                      isExpanded: true,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.slate800),
                                      decoration: _buildInputDecoration(
                                          'Pilih vendor supplier'),
                                      items: _vendors
                                          .map((v) => DropdownMenuItem<int?>(
                                                value: v.id,
                                                child: Text(
                                                    '${v.name} (${v.code})',
                                                    style: const TextStyle(
                                                        fontSize: 13)),
                                              ))
                                          .toList(),
                                      onChanged: (val) => setState(
                                          () => _selectedVendorId = val),
                                      validator: (v) => v == null
                                          ? 'Vendor wajib dipilih'
                                          : null,
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              _buildLabel('TANGGAL DOKUMEN'),
                                              const SizedBox(height: 6),
                                              TextFormField(
                                                controller: _poDateController,
                                                readOnly: true,
                                                style: const TextStyle(
                                                    fontSize: 13),
                                                decoration:
                                                    _buildInputDecoration(
                                                            'Pilih Tanggal')
                                                        .copyWith(
                                                  suffixIcon: const Icon(
                                                      Icons.calendar_today,
                                                      size: 16),
                                                ),
                                                onTap: () => _selectDate(
                                                    _poDateController),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              _buildLabel(
                                                  'TGL DIBUTUHKAN (OPT)'),
                                              const SizedBox(height: 6),
                                              TextFormField(
                                                controller:
                                                    _requiredDateController,
                                                readOnly: true,
                                                style: const TextStyle(
                                                    fontSize: 13),
                                                decoration:
                                                    _buildInputDecoration(
                                                            'Pilih Tanggal')
                                                        .copyWith(
                                                  suffixIcon: const Icon(
                                                      Icons.calendar_today,
                                                      size: 16),
                                                ),
                                                onTap: () => _selectDate(
                                                    _requiredDateController),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    _buildLabel('CATATAN / KETERANGAN'),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: _notesController,
                                      maxLines: 2,
                                      style: const TextStyle(fontSize: 13),
                                      decoration: _buildInputDecoration(
                                          'Masukkan catatan PO...'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],

                          // 2. Dynamic PO Items rows
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildSectionTitle('DAFTAR RENCANA BARANG PO'),
                              TextButton.icon(
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('Tambah Baris',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                onPressed: _addItemRow,
                              )
                            ],
                          ),
                          const SizedBox(height: 8),

                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _itemRows.length,
                            itemBuilder: (context, index) {
                              final row = _itemRows[index];
                              return _buildItemRowWidget(row, index);
                            },
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Summary & Save bar
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: const Border(
                          top: BorderSide(color: AppColors.border)),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.slate900.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, -3),
                        )
                      ],
                    ),
                    child: SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('TOTAL ESTIMASI NILAI PO',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                      color: AppColors.slate500)),
                              Text(
                                _formatRupiah(_calculateTotalAmount()),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    color: AppColors.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12))),
                              onPressed: _isSubmitting ? null : _saveForm,
                              child: _isSubmitting
                                  ? const CustomLoader(
                                      size: 20, color: Colors.white)
                                  : Text(
                                      isEditMode
                                          ? 'Simpan Perubahan PO'
                                          : 'Buat & Simpan Draft PO',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                            ),
                          )
                        ],
                      ),
                    ),
                  )
                ],
              ),
            ),
    );
  }

  Widget _buildItemRowWidget(Map<String, dynamic> row, int index) {
    final qty = double.tryParse(row['qtyController'].text) ?? 0.0;
    final price = double.tryParse(row['priceController'].text) ?? 0.0;
    final subtotal = qty * price;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Baris Item #${index + 1}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      color: AppColors.slate400)),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.rose, size: 18),
                onPressed: () => _removeItemRow(index),
              )
            ],
          ),
          const SizedBox(height: 6),

          // Catalog Item Dropdown selection
          _buildLabel('NAMA BARANG KATALOG'),
          const SizedBox(height: 4),
          DropdownButtonFormField<int?>(
            initialValue: row['itemId'],
            isExpanded: true,
            style: const TextStyle(fontSize: 12, color: AppColors.slate800),
            decoration: _buildInputDecoration('Pilih barang'),
            items: _catalogItems
                .map((item) => DropdownMenuItem<int?>(
                      value: item.id,
                      child: Text('${item.name} (${item.sku})',
                          style: const TextStyle(fontSize: 12)),
                    ))
                .toList(),
            onChanged: (val) {
              if (val != null) {
                final selectedItem =
                    _catalogItems.firstWhere((item) => item.id == val);
                setState(() {
                  row['itemId'] = val;
                  row['priceController'].text =
                      selectedItem.lastPrice.toString();
                });
              }
            },
          ),
          const SizedBox(height: 12),

          // Qty & Price Input
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('QUANTITY (QTY)'),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: row['qtyController'],
                      keyboardType: TextInputType.number,
                      style: const TextStyle(fontSize: 13),
                      decoration: _buildInputDecoration('Cth: 10'),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Wajib';
                        if (double.tryParse(v) == null || double.parse(v) <= 0)
                          return 'Format';
                        return null;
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
                    _buildLabel('HARGA SATUAN (RP)'),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: row['priceController'],
                      keyboardType: TextInputType.number,
                      style: const TextStyle(fontSize: 13),
                      decoration: _buildInputDecoration('Harga satuan'),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Wajib';
                        if (double.tryParse(v) == null || double.parse(v) < 0)
                          return 'Format';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row Live Subtotal
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Subtotal:',
                  style: TextStyle(fontSize: 11, color: AppColors.slate400)),
              Text(_formatRupiah(subtotal),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: AppColors.slate800)),
            ],
          )
        ],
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.slate500,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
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
