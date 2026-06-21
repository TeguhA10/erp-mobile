import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/purchase_order_service.dart';
import '../../../models/purchase_order.dart';
import '../../../constants/colors.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/custom_loader.dart';
import 'po_form_screen.dart';

class PurchaseOrderDetailScreen extends StatefulWidget {
  final int poId;

  const PurchaseOrderDetailScreen({super.key, required this.poId});

  @override
  State<PurchaseOrderDetailScreen> createState() =>
      _PurchaseOrderDetailScreenState();
}

class _PurchaseOrderDetailScreenState extends State<PurchaseOrderDetailScreen> {
  final PurchaseOrderService _poService = PurchaseOrderService();

  PurchaseOrder? _po;
  bool _isLoading = true;
  bool _actionLoading = false;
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
      final data = await _poService.getById(widget.poId);
      setState(() {
        _po = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _executeAction(String actionType) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Eksekusi Tindakan $actionType?'),
        content: Text(
            'Apakah Anda yakin ingin mengeksekusi tindakan $actionType untuk Purchase Order ini?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  actionType == 'Cancel' ? AppColors.rose : AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(actionType),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        setState(() => _actionLoading = true);
        if (actionType == 'Submit') {
          await _poService.submit(widget.poId);
        } else if (actionType == 'Approve') {
          await _poService.approve(widget.poId);
        } else if (actionType == 'Cancel') {
          await _poService.cancel(widget.poId);
        }
        _fetchDetails();
      } catch (e) {
        setState(() => _error = 'Gagal mengeksekusi tindakan $actionType: $e');
      } finally {
        setState(() => _actionLoading = false);
      }
    }
  }

  Future<void> _showRejectReasonDialog() async {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tolak Purchase Order'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Masukkan alasan penolakan PO ini. Alasan ini akan dicatat dalam timeline log perubahan.',
                style: TextStyle(fontSize: 12, color: AppColors.slate500),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: reasonController,
                maxLines: 3,
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(
                  hintText:
                      'Cth: Harga satuan terlalu mahal / Anggaran tidak mencukupi.',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Alasan penolakan wajib diisi'
                    : null,
              )
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.rose, foregroundColor: Colors.white),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Tolak PO'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        setState(() => _actionLoading = true);
        await _poService.reject(widget.poId, reasonController.text.trim());
        _fetchDetails();
      } catch (e) {
        setState(() => _error = 'Gagal menolak PO: $e');
      } finally {
        setState(() => _actionLoading = false);
      }
    }
  }

  Future<void> _showReceiveDateDialog() async {
    final dateController = TextEditingController(
        text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final formKey = GlobalKey<FormState>();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Terima Barang (Receive PO)'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tentukan tanggal pengiriman barang yang sebenarnya untuk menyelesaikan Purchase Order ini.',
                  style: TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: dateController,
                  readOnly: true,
                  style: const TextStyle(fontSize: 13),
                  decoration: const InputDecoration(
                    suffixIcon: Icon(Icons.calendar_today, size: 16),
                    border: OutlineInputBorder(),
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setStateDialog(() {
                        dateController.text =
                            DateFormat('yyyy-MM-dd').format(picked);
                      });
                    }
                  },
                )
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Simpan Penerimaan'),
            ),
          ],
        ),
      ),
    );

    if (confirm == true) {
      try {
        setState(() => _actionLoading = true);
        await _poService.receive(widget.poId, dateController.text);
        _fetchDetails();
      } catch (e) {
        setState(() => _error = 'Gagal menyimpan penerimaan: $e');
      } finally {
        setState(() => _actionLoading = false);
      }
    }
  }

  String _formatRupiah(double val) {
    final format =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return format.format(val);
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '-';
    try {
      final parsed = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy', 'id_ID').format(parsed);
    } catch (e) {
      return dateStr;
    }
  }

  String _formatDateTime(String dateTimeStr) {
    if (dateTimeStr.isEmpty) return '-';
    try {
      final parsed = DateTime.parse(dateTimeStr).toLocal();
      return DateFormat('dd MMM yyyy HH:mm', 'id_ID').format(parsed);
    } catch (e) {
      return dateTimeStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    // Roles checking helpers
    final isCreator = user?.id == _po?.creatorId;
    final isSuperadmin = user?.roleId == 'superadmin';
    final isPurchasingAdmin = user?.roleId == 'admin_purchasing';
    final isBranchAdmin =
        user?.roleId == 'admin_cabang' && user?.branchId == _po?.branchId;
    final isBranchStaff =
        user?.roleId == 'staff_purchasing' && user?.branchId == _po?.branchId;

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text(
          'Detail Purchase Order',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.slate800,
        elevation: 0,
      ),
      body: _isLoading
          ? const CustomLoader()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.roseLight,
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: AppColors.rose.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline,
                              color: AppColors.rose),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(_error,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.roseDark,
                                      fontWeight: FontWeight.bold))),
                          GestureDetector(
                              onTap: () => setState(() => _error = ''),
                              child: const Icon(Icons.close,
                                  size: 16, color: AppColors.rose)),
                        ],
                      ),
                    ),

                  // 1. Contextual Action Buttons depending on PO status & User roles
                  if (!_actionLoading && _po != null) ...[
                    _buildPOActionButtons(
                      status: _po!.status,
                      isCreator: isCreator,
                      isSuperadmin: isSuperadmin,
                      isPurchasingAdmin: isPurchasingAdmin,
                      isBranchAdmin: isBranchAdmin,
                      isBranchStaff: isBranchStaff,
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (_actionLoading) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: CustomLoader(size: 24),
                    )
                  ],

                  // 2. Metadata details
                  _buildSectionTitle('INFORMASI DOKUMEN PO'),
                  _buildPOMetadataCard(),
                  const SizedBox(height: 16),

                  // 3. Supplier Card
                  _buildSectionTitle('DETAIL VENDOR SUPPLIER'),
                  _buildVendorDetailsCard(),
                  const SizedBox(height: 16),

                  // 4. Notes
                  _buildSectionTitle('CATATAN / KETERANGAN'),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      _po!.catatan.isNotEmpty ? _po!.catatan : '-',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.slate700),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 5. PO Items listing
                  _buildSectionTitle('RINCIAN ITEM BARANG'),
                  _buildPOItemsCard(),
                  const SizedBox(height: 16),

                  // 6. Workflow Timeline logs
                  _buildSectionTitle('TIMELINE PERUBAHAN STATUS'),
                  _buildWorkflowTimelineCard(),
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

  Widget _buildPOActionButtons({
    required String status,
    required bool isCreator,
    required bool isSuperadmin,
    required bool isPurchasingAdmin,
    required bool isBranchAdmin,
    required bool isBranchStaff,
  }) {
    final statusLower = status.toLowerCase();
    List<Widget> buttons = [];

    // Draft Actions
    if (statusLower == 'draft' && (isCreator || isSuperadmin)) {
      buttons.add(
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            icon: const Icon(Icons.edit, size: 14),
            label: const Text('Ubah Items', style: TextStyle(fontSize: 12)),
            onPressed: () async {
              final res = await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) =>
                        PurchaseOrderFormScreen(purchaseOrder: _po)),
              );
              if (res == true) _fetchDetails();
            },
          ),
        ),
      );
      buttons.add(const SizedBox(width: 8));
      buttons.add(
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.play_arrow, size: 14),
            label:
                const Text('Ajukan (Submit)', style: TextStyle(fontSize: 12)),
            onPressed: () => _executeAction('Submit'),
          ),
        ),
      );
      buttons.add(const SizedBox(width: 8));
      buttons.add(
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.rose),
              foregroundColor: AppColors.rose,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.block, size: 14),
            label: const Text('Batalkan', style: TextStyle(fontSize: 12)),
            onPressed: () => _executeAction('Cancel'),
          ),
        ),
      );
    }

    // Submitted Actions
    if (statusLower == 'submitted') {
      if (isPurchasingAdmin || isSuperadmin) {
        buttons.add(
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.check_circle_outline, size: 14),
              label: const Text('Approve', style: TextStyle(fontSize: 12)),
              onPressed: () => _executeAction('Approve'),
            ),
          ),
        );
        buttons.add(const SizedBox(width: 8));
        buttons.add(
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.rose,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.cancel_outlined, size: 14),
              label: const Text('Reject', style: TextStyle(fontSize: 12)),
              onPressed: _showRejectReasonDialog,
            ),
          ),
        );
      }
      if (isCreator || isSuperadmin) {
        if (buttons.isNotEmpty) buttons.add(const SizedBox(width: 8));
        buttons.add(
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.rose),
                foregroundColor: AppColors.rose,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.block, size: 14),
              label: const Text('Batalkan PO', style: TextStyle(fontSize: 12)),
              onPressed: () => _executeAction('Cancel'),
            ),
          ),
        );
      }
    }

    // Approved Actions
    if (statusLower == 'approved' &&
        (isBranchAdmin || isBranchStaff || isSuperadmin)) {
      buttons.add(
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.local_shipping, size: 14),
            label: const Text('Terima Barang (Receive)',
                style: TextStyle(fontSize: 12)),
            onPressed: _showReceiveDateDialog,
          ),
        ),
      );
    }

    if (buttons.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: buttons,
    );
  }

  Widget _buildPOMetadataCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildRow('Nomor PO Document', _po!.poNumber, isMono: true),
          const Divider(height: 20),
          _buildRow('Tanggal Diajukan', _formatDate(_po!.createdAt)),
          const Divider(height: 20),
          _buildRow('Cabang Peminta', _po!.branchName),
          const Divider(height: 20),
          _buildRow('Diajukan Oleh', _po!.creatorName),
          const Divider(height: 20),
          _buildRow(
              'Tanggal Pengiriman',
              _po!.tanggalPengiriman.isNotEmpty
                  ? _formatDate(_po!.tanggalPengiriman)
                  : '-'),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Status PO',
                  style: TextStyle(fontSize: 12, color: AppColors.slate500)),
              StatusBadge(status: _po!.status),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildVendorDetailsCard() {
    final v = _po!.vendorDetails;
    if (v == null) return const SizedBox.shrink();

    final contact = v['contact'] ?? v['contact_person'] ?? '-';
    final email = v['email'] ?? '-';
    final address = v['address'] ?? '-';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            v['name'] ?? '',
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppColors.slate800),
          ),
          const SizedBox(height: 2),
          Text(
            v['code'] ?? '',
            style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 10,
                color: AppColors.slate400),
          ),
          const Divider(height: 24),
          _buildRow('Narahubung', contact),
          const Divider(height: 20),
          _buildRow('Email Resmi', email),
          const Divider(height: 20),
          _buildRow('Alamat Kantor', address),
        ],
      ),
    );
  }

  Widget _buildPOItemsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _po!.items.length,
            separatorBuilder: (context, index) => const Divider(height: 20),
            itemBuilder: (context, index) {
              final item = _po!.items[index];
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.itemName,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.slate800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'SKU: ${item.itemSku}  |  Kategori: ${item.itemCategory}',
                          style: const TextStyle(
                              fontSize: 10, color: AppColors.slate400),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${item.qty} Qty x ${_formatRupiah(item.price)}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.slate500),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _formatRupiah(item.subtotal),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.slate800),
                  )
                ],
              );
            },
          ),
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TOTAL NILAI PO',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.slate400),
              ),
              Text(
                _formatRupiah(_po!.totalAmount),
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary),
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildWorkflowTimelineCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _po!.timeline.length,
        itemBuilder: (context, index) {
          final event = _po!.timeline[index];
          final isLast = index == _po!.timeline.length - 1;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Circle and line indicator
              Column(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.slate50,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary),
                      ),
                    ),
                  ),
                  if (!isLast)
                    Container(
                      width: 2,
                      height: 32,
                      color: AppColors.slate200,
                    )
                ],
              ),
              const SizedBox(width: 12),

              // Event description text
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            event.status,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: AppColors.slate800),
                          ),
                          Text(
                            _formatDateTime(event.timestamp),
                            style: const TextStyle(
                                fontSize: 9,
                                color: AppColors.slate400,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        event.note,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.slate500),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              )
            ],
          );
        },
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isMono = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.slate500),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.slate800,
            fontFamily: isMono ? 'monospace' : null,
          ),
        ),
      ],
    );
  }
}
