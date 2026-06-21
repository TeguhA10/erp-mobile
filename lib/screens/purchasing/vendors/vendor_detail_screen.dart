import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/vendor_service.dart';
import '../../../models/vendor.dart';
import '../../../constants/colors.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/custom_loader.dart';
import 'vendor_form_screen.dart';

class VendorDetailScreen extends StatefulWidget {
  final int vendorId;

  const VendorDetailScreen({super.key, required this.vendorId});

  @override
  State<VendorDetailScreen> createState() => _VendorDetailScreenState();
}

class _VendorDetailScreenState extends State<VendorDetailScreen> {
  final VendorService _vendorService = VendorService();

  Vendor? _vendor;
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      final data = await _vendorService.getById(widget.vendorId);
      setState(() {
        _vendor = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _deactivateVendor() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nonaktifkan Vendor?'),
        content: Text('Apakah Anda yakin ingin menonaktifkan vendor "${_vendor?.name}"? Akun ini tidak akan bisa digunakan untuk membuat PO baru.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.rose, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        setState(() => _isLoading = true);
        await _vendorService.delete(widget.vendorId);
        _fetchDetails();
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menonaktifkan vendor: $e'), backgroundColor: AppColors.rose),
          );
        }
      }
    }
  }

  String _formatRupiah(double val) {
    final format = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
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

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    final bool canWrite = user != null && (user.isSuperadmin || user.isAdminPurchasing);

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Detail Vendor',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
        actions: [
          if (canWrite && _vendor != null) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => VendorFormScreen(vendor: _vendor),
                  ),
                );
                if (result == true) {
                  _fetchDetails();
                }
              },
            ),
            if (_vendor!.active)
              IconButton(
                icon: const Icon(Icons.block_outlined, color: AppColors.rose),
                onPressed: _deactivateVendor,
              )
          ]
        ],
      ),
      body: _isLoading
          ? const CustomLoader()
          : _error.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 54, color: AppColors.rose),
                        const SizedBox(height: 16),
                        Text(
                          _error,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.rose, fontSize: 14),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _fetchDetails,
                          child: const Text('Coba Lagi'),
                        )
                      ],
                    ),
                  ),
                )
              : _vendor == null
                  ? const Center(child: Text('Vendor tidak ditemukan'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Profile section
                          _buildProfileHeader(),
                          const SizedBox(height: 20),

                          _buildSectionTitle('INFORMASI SUPORTING & LEGAL'),
                          _buildLegalCard(),
                          const SizedBox(height: 20),

                          _buildSectionTitle('RIWAYAT TRANSAKSI PO'),
                          _buildHistoryCard(),
                          const SizedBox(height: 32),
                        ],
                      ),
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

  Widget _buildProfileHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.amberLight,
            child: Text(
              _vendor!.name.isNotEmpty ? _vendor!.name[0].toUpperCase() : 'V',
              style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.bold, fontSize: 24),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _vendor!.name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.slate800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kode Supplier: ${_vendor!.code}',
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: AppColors.slate500, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                StatusBadge(status: _vendor!.active ? 'active' : 'inactive'),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildLegalCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildDetailRow(Icons.contact_phone_outlined, 'Narahubung & Telepon', _vendor!.contact),
          const Divider(height: 24),
          _buildDetailRow(Icons.email_outlined, 'Email Resmi', _vendor!.email),
          const Divider(height: 24),
          _buildDetailRow(Icons.place_outlined, 'Alamat Kantor', _vendor!.address),
          const Divider(height: 24),
          _buildDetailRow(Icons.assignment_outlined, 'NPWP Perusahaan', _vendor!.npwp, isMono: true),
          const Divider(height: 24),
          _buildDetailRow(Icons.payment_outlined, 'Termin Pembayaran (TOP)', '${_vendor!.paymentTermDays} Hari'),
        ],
      ),
    );
  }

  Widget _buildHistoryCard() {
    final history = _vendor!.poHistory;

    if (history.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'Belum ada transaksi purchase order untuk vendor ini.',
            style: TextStyle(color: AppColors.slate400, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: history.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final po = history[index];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  po.poNumber,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'monospace'),
                ),
                StatusBadge(status: po.status),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Cabang: ${po.branchName}\n${_formatDate(po.createdAt)}',
                    style: const TextStyle(fontSize: 11, color: AppColors.slate500, height: 1.3),
                  ),
                  Text(
                    _formatRupiah(po.totalAmount),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.slate800),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {bool isMono = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.slate400, size: 20),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: const TextStyle(color: AppColors.slate400, fontSize: 9, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  color: AppColors.slate800,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  fontFamily: isMono ? 'monospace' : null,
                ),
              ),
            ],
          ),
        )
      ],
    );
  }
}
