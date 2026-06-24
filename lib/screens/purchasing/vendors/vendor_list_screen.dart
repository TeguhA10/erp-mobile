import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/vendor_service.dart';
import '../../../models/vendor.dart';
import '../../../constants/colors.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/custom_loader.dart';
import 'vendor_detail_screen.dart';
import 'vendor_form_screen.dart';

class VendorListScreen extends StatefulWidget {
  const VendorListScreen({super.key});

  @override
  State<VendorListScreen> createState() => _VendorListScreenState();
}

class _VendorListScreenState extends State<VendorListScreen> {
  final VendorService _vendorService = VendorService();

  List<Vendor> _vendors = [];
  bool _isLoading = true;

  // Filters
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = '';

  // Pagination
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchVendors();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchVendors() async {
    try {
      setState(() => _isLoading = true);
      final res = await _vendorService.getAll(
        page: _currentPage,
        limit: 10,
        search: _searchController.text.trim(),
        status: _selectedStatus.isNotEmpty ? _selectedStatus : null,
      );

      setState(() {
        _vendors = res['data'] as List<Vendor>;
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
              content: Text('Gagal memuat vendor: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedStatus = '';
      _currentPage = 1;
    });
    _fetchVendors();
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    final bool canWrite =
        user != null && (user.isSuperadmin || user.isAdminPurchasing);

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Daftar Vendor Supplier',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          if (_selectedStatus.isNotEmpty || _searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.filter_alt_off, color: AppColors.rose),
              onPressed: _clearFilters,
            )
        ],
      ),
      drawer: const AppDrawer(activeRoute: '/vendors'),
      body: Column(
        children: [
          // Filter & Search bar
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau kode vendor...',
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
                      _fetchVendors();
                    },
                  ),
                ),
                const SizedBox(width: 8),

                // Status Dropdown filter
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppColors.slate50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButton<String>(
                    value: _selectedStatus,
                    underline: const SizedBox.shrink(),
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.slate700,
                        fontWeight: FontWeight.bold),
                    items: const [
                      DropdownMenuItem(value: '', child: Text('Semua Status')),
                      DropdownMenuItem(value: 'active', child: Text('Aktif')),
                      DropdownMenuItem(
                          value: 'inactive', child: Text('Nonaktif')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedStatus = val;
                          _currentPage = 1;
                        });
                        _fetchVendors();
                      }
                    },
                  ),
                )
              ],
            ),
          ),

          // Vendor List
          Expanded(
            child: _isLoading
                ? const CustomLoader()
                : _vendors.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.business_center_outlined,
                                size: 64, color: AppColors.slate300),
                            SizedBox(height: 16),
                            Text(
                              'Tidak ada data vendor ditemukan',
                              style: TextStyle(
                                  color: AppColors.slate500,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchVendors,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _vendors.length,
                          itemBuilder: (context, index) {
                            final vendor = _vendors[index];
                            return _buildVendorCard(vendor);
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
                    'Menampilkan ${_vendors.length} dari $_totalCount',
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
                                _fetchVendors();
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
                                _fetchVendors();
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
      floatingActionButton: canWrite
          ? FloatingActionButton(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const VendorFormScreen()),
                );
                if (result == true) {
                  _fetchVendors();
                }
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildVendorCard(Vendor vendor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => VendorDetailScreen(vendorId: vendor.id),
            ),
          ).then((value) => _fetchVendors());
        },
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.amberLight,
          child: Text(
            vendor.name.isNotEmpty ? vendor.name[0].toUpperCase() : 'V',
            style: const TextStyle(
                color: AppColors.amber,
                fontWeight: FontWeight.bold,
                fontSize: 18),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                vendor.name,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.slate800),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(status: vendor.active ? 'active' : 'inactive'),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'KODE: ${vendor.code}',
                style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: AppColors.slate500,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.contact_phone_outlined,
                      size: 13, color: AppColors.slate400),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      vendor.contact,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.slate500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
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
