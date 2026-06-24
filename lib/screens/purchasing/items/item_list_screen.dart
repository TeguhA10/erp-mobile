import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/item_service.dart';
import '../../../models/item.dart';
import '../../../constants/colors.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/custom_loader.dart';
import 'item_form_screen.dart';

class ItemListScreen extends StatefulWidget {
  const ItemListScreen({super.key});

  @override
  State<ItemListScreen> createState() => _ItemListScreenState();
}

class _ItemListScreenState extends State<ItemListScreen> {
  final ItemService _itemService = ItemService();

  List<Item> _items = [];
  bool _isLoading = true;

  // Search/Filters
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = '';
  String _selectedStatus = '';

  // Pagination
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _fetchItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchItems() async {
    try {
      setState(() => _isLoading = true);
      final res = await _itemService.getAll(
        page: _currentPage,
        limit: 10,
        search: _searchController.text.trim(),
        category: _selectedCategory.isNotEmpty ? _selectedCategory : null,
        status: _selectedStatus.isNotEmpty ? _selectedStatus : null,
      );

      setState(() {
        _items = res['data'] as List<Item>;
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
              content: Text('Gagal memuat barang: $e'),
              backgroundColor: AppColors.rose),
        );
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedCategory = '';
      _selectedStatus = '';
      _currentPage = 1;
    });
    _fetchItems();
  }

  String _formatRupiah(double val) {
    final format =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return format.format(val);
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
          'Katalog Barang ERP',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          if (_selectedCategory.isNotEmpty ||
              _selectedStatus.isNotEmpty ||
              _searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.filter_alt_off, color: AppColors.rose),
              onPressed: _clearFilters,
            )
        ],
      ),
      drawer: const AppDrawer(activeRoute: '/items'),
      body: Column(
        children: [
          // Filter & Search Box
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Cari barang atau SKU...',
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
                      _fetchItems();
                    },
                  ),
                ),
                const SizedBox(width: 8),

                // Category filter dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppColors.slate50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Builder(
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
                      if (_selectedCategory.isNotEmpty &&
                          !categories.contains(_selectedCategory)) {
                        categories.add(_selectedCategory);
                      }
                      return DropdownButton<String>(
                        value: _selectedCategory,
                        underline: const SizedBox.shrink(),
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.slate700,
                            fontWeight: FontWeight.bold),
                        items: [
                          const DropdownMenuItem(
                              value: '', child: Text('Kategori')),
                          ...categories.map((cat) =>
                              DropdownMenuItem(value: cat, child: Text(cat))),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedCategory = val;
                              _currentPage = 1;
                            });
                            _fetchItems();
                          }
                        },
                      );
                    },
                  ),
                )
              ],
            ),
          ),

          // Items List
          Expanded(
            child: _isLoading
                ? const CustomLoader()
                : _items.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inventory_2_outlined,
                                size: 64, color: AppColors.slate300),
                            SizedBox(height: 16),
                            Text(
                              'Tidak ada data barang ditemukan',
                              style: TextStyle(
                                  color: AppColors.slate500,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchItems,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            return _buildItemCard(item, canWrite);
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
                    'Menampilkan ${_items.length} dari $_totalCount',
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
                                _fetchItems();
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
                                _fetchItems();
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
                      builder: (context) => const ItemFormScreen()),
                );
                if (result == true) {
                  _fetchItems();
                }
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildItemCard(Item item, bool canWrite) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: const CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.tealLight,
          child:
              Icon(Icons.inventory_2_outlined, color: AppColors.teal, size: 20),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.name,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.slate800),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(status: item.active ? 'active' : 'inactive'),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'SKU: ${item.sku}',
                    style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: AppColors.slate500,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: AppColors.slate100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      item.category,
                      style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.slate500,
                          fontWeight: FontWeight.bold),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Default Vendor: ${item.defaultVendorName}',
                style: const TextStyle(fontSize: 11, color: AppColors.slate500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'Harga: ${_formatRupiah(item.lastPrice)} / ${item.unit}',
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold),
              )
            ],
          ),
        ),
        trailing: canWrite
            ? IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => ItemFormScreen(item: item)),
                  );
                  if (result == true) {
                    _fetchItems();
                  }
                },
              )
            : null,
      ),
    );
  }
}
