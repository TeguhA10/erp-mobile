import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../services/vendor_service.dart';
import '../../../services/item_service.dart';
import '../../../services/purchase_order_service.dart';
import '../../../models/purchase_order.dart';
import '../../../constants/colors.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/custom_loader.dart';

class PurchasingDashboardScreen extends StatefulWidget {
  const PurchasingDashboardScreen({super.key});

  @override
  State<PurchasingDashboardScreen> createState() =>
      _PurchasingDashboardScreenState();
}

class _PurchasingDashboardScreenState extends State<PurchasingDashboardScreen> {
  final VendorService _vendorService = VendorService();
  final ItemService _itemService = ItemService();
  final PurchaseOrderService _poService = PurchaseOrderService();

  int _totalVendors = 0;
  int _totalItems = 0;
  int _totalPos = 0;
  double _totalPoValue = 0.0;

  // Status breakdown states
  Map<String, int> _poStatusCounts = {};
  Map<String, double> _poStatusValues = {};

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPurchasingStats();
  }

  Future<void> _loadPurchasingStats() async {
    try {
      setState(() => _isLoading = true);

      final results = await Future.wait([
        _vendorService.getAll(limit: 1),
        _itemService.getAll(limit: 1),
        _poService.getAll(limit: 1000),
      ]);

      final vendorRes = results[0];
      final itemRes = results[1];
      final poRes = results[2];

      final vendorsCount = vendorRes['meta']['total'] as int? ?? 0;
      final itemsCount = itemRes['meta']['total'] as int? ?? 0;

      final List<PurchaseOrder> poList =
          List<PurchaseOrder>.from(poRes['data'] ?? []);

      // Calculate totals
      final totalPOs = poList.length;
      double totalValue = 0.0;

      final Map<String, int> statusCounts = {
        'Draft': 0,
        'Submitted': 0,
        'Approved': 0,
        'Rejected': 0,
        'Received': 0,
        'Cancelled': 0,
      };

      final Map<String, double> statusValues = {
        'Draft': 0.0,
        'Submitted': 0.0,
        'Approved': 0.0,
        'Rejected': 0.0,
        'Received': 0.0,
        'Cancelled': 0.0,
      };

      for (var po in poList) {
        // Normalize status to match map keys (e.g. 'draft' -> 'Draft')
        final rawStatus = po.status.trim();
        final status = rawStatus.isNotEmpty
            ? rawStatus[0].toUpperCase() + rawStatus.substring(1).toLowerCase()
            : rawStatus;
        statusCounts[status] = (statusCounts[status] ?? 0) + 1;
        statusValues[status] = (statusValues[status] ?? 0.0) + po.totalAmount;

        if (status != 'Cancelled' && status != 'Rejected') {
          totalValue += po.totalAmount;
        }
      }

      setState(() {
        _totalVendors = vendorsCount;
        _totalItems = itemsCount;
        _totalPos = totalPOs;
        _totalPoValue = totalValue;
        _poStatusCounts = statusCounts;
        _poStatusValues = statusValues;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal memuat data statistik purchasing: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  String _formatRupiah(double val) {
    final format =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return format.format(val);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Purchasing Stats',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPurchasingStats,
          )
        ],
      ),
      drawer: const AppDrawer(activeRoute: '/purchasing'),
      body: _isLoading
          ? const CustomLoader()
          : RefreshIndicator(
              onRefresh: _loadPurchasingStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Overview stats cards
                    _buildOverviewCardGrid(),
                    const SizedBox(height: 24),

                    // Section: Status Breakdown list
                    const Text(
                      'RINCIAN PO BERDASARKAN STATUS',
                      style: TextStyle(
                        color: AppColors.slate500,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 12),

                    _buildStatusItemRow(
                        'Draft', Icons.edit_note, AppColors.slate400),
                    _buildStatusItemRow(
                        'Submitted', Icons.pending_outlined, AppColors.primary),
                    _buildStatusItemRow(
                        'Approved', Icons.check_circle_outline, AppColors.teal),
                    _buildStatusItemRow(
                        'Rejected', Icons.cancel_outlined, AppColors.rose),
                    _buildStatusItemRow(
                        'Received', Icons.local_shipping_outlined, Colors.teal),
                    _buildStatusItemRow(
                        'Cancelled', Icons.block_outlined, AppColors.slate500),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildOverviewCardGrid() {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.25,
      children: [
        _buildSummaryCard(Icons.business_center, AppColors.amber,
            'Total Supplier/Vendor', '$_totalVendors'),
        _buildSummaryCard(Icons.inventory_2, AppColors.teal,
            'Katalog Barang (Items)', '$_totalItems'),
        _buildSummaryCard(Icons.description, AppColors.primary,
            'Total Dokumen PO', '$_totalPos'),
        _buildSummaryCard(Icons.monetization_on, AppColors.rose,
            'Nilai Transaksi PO', _formatRupiah(_totalPoValue),
            isCompact: true),
      ],
    );
  }

  Widget _buildSummaryCard(
      IconData icon, Color color, String label, String value,
      {bool isCompact = false}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.slate400,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isCompact ? 13 : 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.slate800,
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildStatusItemRow(String status, IconData icon, Color color) {
    final count = _poStatusCounts[status] ?? 0;
    final value = _poStatusValues[status] ?? 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.slate800),
                ),
                Text(
                  '$count PO Terdaftar',
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.slate400),
                )
              ],
            ),
          ),
          Text(
            _formatRupiah(value),
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.slate800),
          )
        ],
      ),
    );
  }
}
