import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/purchase_order_service.dart';
import '../../../services/branch_service.dart';
import '../../../services/vendor_service.dart';
import '../../../models/purchase_order.dart';
import '../../../models/branch.dart';
import '../../../models/vendor.dart';
import '../../../constants/colors.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/custom_loader.dart';
import 'po_detail_screen.dart';
import 'po_form_screen.dart';

class PurchaseOrderListScreen extends StatefulWidget {
  const PurchaseOrderListScreen({super.key});

  @override
  State<PurchaseOrderListScreen> createState() =>
      _PurchaseOrderListScreenState();
}

class _PurchaseOrderListScreenState extends State<PurchaseOrderListScreen> {
  final PurchaseOrderService _poService = PurchaseOrderService();
  final BranchService _branchService = BranchService();
  final VendorService _vendorService = VendorService();

  List<PurchaseOrder> _purchaseOrders = [];
  List<Branch> _branches = [];
  List<Vendor> _vendors = [];
  bool _isLoading = true;

  // Search & Filter
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = '';
  int? _selectedBranchId;
  int? _selectedVendorId;
  String _startDate = '';
  String _endDate = '';

  // Pagination
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchPOs();
    _loadLookups();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLookups() async {
    try {
      final results = await Future.wait([
        _branchService.getAll(),
        _vendorService.getAll(),
      ]);
      setState(() {
        _branches = results[0] as List<Branch>;
        _vendors = (results[1] as Map<String, dynamic>)['data'] as List<Vendor>;
      });
    } catch (e) {
      // ignore
    }
  }

  Future<void> _fetchPOs() async {
    try {
      setState(() => _isLoading = true);

      final res = await _poService.getAll(
        page: _currentPage,
        limit: 10,
        search: _searchController.text.trim(),
        status: _selectedStatus.isNotEmpty ? _selectedStatus : null,
        branchId: _selectedBranchId,
        vendorId: _selectedVendorId,
        startDate: _startDate.isNotEmpty ? _startDate : null,
        endDate: _endDate.isNotEmpty ? _endDate : null,
      );

      setState(() {
        _purchaseOrders = res['data'] as List<PurchaseOrder>;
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
          SnackBar(
              content: Text('Gagal memuat PO: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedStatus = '';
      _selectedBranchId = null;
      _selectedVendorId = null;
      _startDate = '';
      _endDate = '';
      _currentPage = 1;
    });
    _fetchPOs();
  }

  String _formatRupiah(double val) {
    final format =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return format.format(val);
  }

  String _formatDate(String isoDate) {
    if (isoDate.isEmpty) return '-';
    try {
      final parsed = DateTime.parse(isoDate);
      return DateFormat('dd MMM yyyy', 'id_ID').format(parsed);
    } catch (e) {
      return isoDate;
    }
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _startDate.isNotEmpty && _endDate.isNotEmpty
          ? DateTimeRange(
              start: DateTime.parse(_startDate), end: DateTime.parse(_endDate))
          : null,
    );

    if (picked != null) {
      setState(() {
        _startDate = DateFormat('yyyy-MM-dd').format(picked.start);
        _endDate = DateFormat('yyyy-MM-dd').format(picked.end);
        _currentPage = 1;
      });
      _fetchPOs();
    }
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
                        'Filter Purchase Order',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.slate800),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            _selectedBranchId = null;
                            _selectedVendorId = null;
                            _selectedStatus = '';
                            _startDate = '';
                            _endDate = '';
                          });
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Status
                  const Text('STATUS PO',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.slate500)),
                  DropdownButton<String>(
                    value: _selectedStatus.isEmpty ? null : _selectedStatus,
                    isExpanded: true,
                    hint: const Text('Semua Status',
                        style: TextStyle(fontSize: 13)),
                    items: const [
                      DropdownMenuItem(
                          value: null,
                          child: Text('Semua Status',
                              style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(
                          value: 'Draft',
                          child: Text('Draft', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(
                          value: 'Submitted',
                          child: Text('Submitted',
                              style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(
                          value: 'Approved',
                          child:
                              Text('Approved', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(
                          value: 'Rejected',
                          child:
                              Text('Rejected', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(
                          value: 'Received',
                          child:
                              Text('Received', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(
                          value: 'Cancelled',
                          child: Text('Cancelled',
                              style: TextStyle(fontSize: 13))),
                    ],
                    onChanged: (val) =>
                        setModalState(() => _selectedStatus = val ?? ''),
                  ),
                  const SizedBox(height: 12),

                  // Branch
                  const Text('CABANG PEMINTA',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.slate500)),
                  DropdownButton<int?>(
                    value: _selectedBranchId,
                    isExpanded: true,
                    hint: const Text('Semua Cabang',
                        style: TextStyle(fontSize: 13)),
                    items: [
                      const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua Cabang',
                              style: TextStyle(fontSize: 13))),
                      ..._branches.map((b) => DropdownMenuItem<int?>(
                            value: b.id,
                            child: Text(b.name,
                                style: const TextStyle(fontSize: 13)),
                          )),
                    ],
                    onChanged: (val) =>
                        setModalState(() => _selectedBranchId = val),
                  ),
                  const SizedBox(height: 12),

                  // Vendor
                  const Text('VENDOR SUPPLIER',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.slate500)),
                  DropdownButton<int?>(
                    value: _selectedVendorId,
                    isExpanded: true,
                    hint: const Text('Semua Vendor',
                        style: TextStyle(fontSize: 13)),
                    items: [
                      const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua Vendor',
                              style: TextStyle(fontSize: 13))),
                      ..._vendors.map((v) => DropdownMenuItem<int?>(
                            value: v.id,
                            child: Text(v.name,
                                style: const TextStyle(fontSize: 13)),
                          )),
                    ],
                    onChanged: (val) =>
                        setModalState(() => _selectedVendorId = val),
                  ),
                  const SizedBox(height: 24),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      setState(() => _currentPage = 1);
                      Navigator.pop(context);
                      _fetchPOs();
                    },
                    child: const Text('Terapkan Filter',
                        style: TextStyle(fontWeight: FontWeight.bold)),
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
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Purchase Orders',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range_outlined),
            onPressed: _selectDateRange,
          ),
          IconButton(
            icon: const Icon(Icons.filter_alt_outlined),
            onPressed: _showFilterBottomSheet,
          ),
          if (_selectedStatus.isNotEmpty ||
              _selectedBranchId != null ||
              _selectedVendorId != null ||
              _startDate.isNotEmpty ||
              _searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.filter_alt_off, color: AppColors.rose),
              onPressed: _clearFilters,
            )
        ],
      ),
      drawer: const AppDrawer(activeRoute: '/purchase-orders'),
      body: Column(
        children: [
          // Search box
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Cari nomor PO...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      fillColor: AppColors.slate50,
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (v) {
                      setState(() => _currentPage = 1);
                      _fetchPOs();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.search, size: 20),
                  onPressed: () {
                    setState(() => _currentPage = 1);
                    _fetchPOs();
                  },
                ),
              ],
            ),
          ),

          // Date Range Indicators
          if (_startDate.isNotEmpty && _endDate.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              color: AppColors.primaryLight.withOpacity(0.3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Periode: ${_formatDate(_startDate)} s/d ${_formatDate(_endDate)}',
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _startDate = '';
                        _endDate = '';
                        _currentPage = 1;
                      });
                      _fetchPOs();
                    },
                    child: const Icon(Icons.close,
                        size: 16, color: AppColors.primary),
                  )
                ],
              ),
            ),

          // Purchase Orders List
          Expanded(
            child: _isLoading
                ? const CustomLoader()
                : _purchaseOrders.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.receipt_long_outlined,
                                size: 64, color: AppColors.slate300),
                            SizedBox(height: 16),
                            Text(
                              'Tidak ada Purchase Order ditemukan',
                              style: TextStyle(
                                  color: AppColors.slate500,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchPOs,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _purchaseOrders.length,
                          itemBuilder: (context, index) {
                            final po = _purchaseOrders[index];
                            return _buildPOCard(po);
                          },
                        ),
                      ),
          ),

          // Pagination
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
                    'Menampilkan ${_purchaseOrders.length} dari $_totalCount',
                    style: const TextStyle(
                        color: AppColors.slate500,
                        fontSize: 11,
                        fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: _currentPage > 1
                            ? () {
                                setState(() => _currentPage--);
                                _fetchPOs();
                              }
                            : null,
                      ),
                      Text(
                        '$_currentPage / $_totalPages',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: _currentPage < _totalPages
                            ? () {
                                setState(() => _currentPage++);
                                _fetchPOs();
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => const PurchaseOrderFormScreen()),
          );
          if (result == true) {
            _fetchPOs();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildPOCard(PurchaseOrder po) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PurchaseOrderDetailScreen(poId: po.id),
            ),
          ).then((value) => _fetchPOs());
        },
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              po.poNumber,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  fontFamily: 'monospace',
                  color: AppColors.slate800),
            ),
            StatusBadge(status: po.status),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.store_outlined,
                      size: 14, color: AppColors.slate400),
                  const SizedBox(width: 4),
                  Text(po.branchName,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.slate500)),
                  const SizedBox(width: 14),
                  const Icon(Icons.business_center_outlined,
                      size: 14, color: AppColors.slate400),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      po.vendorName,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.slate500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Diajukan: ${_formatDate(po.createdAt)}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.slate400),
                  ),
                  Text(
                    _formatRupiah(po.totalAmount),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: AppColors.slate800),
                  )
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
