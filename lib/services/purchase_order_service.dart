import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/purchase_order.dart';
import '../utils/type_parser.dart';
import '../utils/error_handler.dart';

class PurchaseOrderService {
  final ApiClient _client = ApiClient();

  Future<Map<String, dynamic>> getAll({
    int? page,
    int? limit,
    String? search,
    String? status,
    int? branchId,
    int? vendorId,
    String? startDate,
    String? endDate,
  }) async {
    try {
      final Map<String, dynamic> query = {};
      if (page != null) query['page'] = page;
      if (limit != null) query['limit'] = limit;
      if (search != null && search.isNotEmpty) query['search'] = search;
      
      if (status != null && status.isNotEmpty) {
        final Map<String, String> statusMap = {
          'Draft': 'draft',
          'Submitted': 'submitted',
          'Approved': 'approved',
          'Rejected': 'rejected',
          'Received': 'received',
          'Cancelled': 'cancelled',
        };
        query['status'] = statusMap[status] ?? status.toLowerCase();
      }

      if (branchId != null) query['branch_id'] = branchId;
      if (vendorId != null) query['vendor_id'] = vendorId;
      if (startDate != null && startDate.isNotEmpty) query['start_date'] = startDate;
      if (endDate != null && endDate.isNotEmpty) query['end_date'] = endDate;

      final response = await _client.dio.get('/api/purchasing/purchase-orders', queryParameters: query);
      if (response.statusCode == 200) {
        final List rawPOs = response.data['data'] ?? response.data ?? [];
        final Map<String, dynamic> rawMeta = response.data['meta'] ?? {
          'page': 1,
          'limit': 10,
          'total': rawPOs.length,
          'total_pages': 1,
        };

        // Fetch users to map creator names (matching purchaseOrderService.js)
        List users = [];
        try {
          final usersRes = await _client.dio.get('/api/auth/users');
          users = usersRes.data is List ? usersRes.data : (usersRes.data['data'] ?? []);
        } catch (e) {
          // ignore user fetch error
        }

        final List<PurchaseOrder> mapped = rawPOs.map((po) {
          final requestedBy = TypeParser.asIntOrNull(po['requested_by']);
          final creator = users.where((u) => u['id'] == requestedBy).firstOrNull;
          final creatorName = creator != null ? creator['name'] as String : 'User #$requestedBy';
          
          final poJson = Map<String, dynamic>.from(po);
          poJson['creatorName'] = creatorName;
          poJson['creatorDetails'] = creator;
          
          return PurchaseOrder.fromJson(poJson);
        }).toList();

        return {
          'data': mapped,
          'meta': {
            'page': rawMeta['page'] ?? 1,
            'limit': rawMeta['limit'] ?? 10,
            'total': rawMeta['total'] ?? 0,
            'totalPages': rawMeta['total_pages'] ?? 1,
          }
        };
      }
      return {'data': <PurchaseOrder>[], 'meta': {'page': 1, 'limit': 10, 'total': 0, 'totalPages': 1}};
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat Purchase Order'));
    }
  }

  Future<PurchaseOrder> getById(int id) async {
    try {
      final response = await _client.dio.get('/api/purchasing/purchase-orders/$id');
      if (response.statusCode == 200) {
        final Map<String, dynamic> poData = response.data['data'] ?? response.data;
        final requestedBy = TypeParser.asIntOrNull(poData['requested_by']);

        Map<String, dynamic>? creator;
        String creatorName = 'User #$requestedBy';
        if (requestedBy != null) {
          try {
            final userRes = await _client.dio.get('/api/auth/users/$requestedBy');
            if (userRes.statusCode == 200) {
              creator = userRes.data['data'] ?? userRes.data;
              creatorName = creator?['name'] ?? 'User #$requestedBy';
            }
          } catch (e) {
            // ignore
          }
        }

        poData['creatorName'] = creatorName;
        poData['creatorDetails'] = creator;

        // Build timeline client-side (same logic as fe-host mapPO)
        final String rawStatus = TypeParser.asString(poData['status']).toLowerCase();
        final String createdAt = TypeParser.asString(
          poData['created_at'] ?? poData['tanggal_po'] ?? DateTime.now().toIso8601String(),
        );
        final String updatedAt = TypeParser.asString(poData['updated_at'] ?? createdAt);
        final String approvedAt = TypeParser.asString(poData['approved_at'] ?? updatedAt);
        final String approvedBy = TypeParser.asString(poData['approved_by'] ?? 'Admin');
        final String rejectionReason = TypeParser.asString(poData['rejection_reason'] ?? 'Tidak ada alasan');
        final String tanggalPengiriman = TypeParser.asString(
          poData['tanggal_pengiriman'] ?? poData['tanggal_delivery'] ?? poData['delivery_date'] ?? updatedAt,
        );

        final List<Map<String, dynamic>> timeline = [];

        // 1. Draft — always present
        timeline.add({
          'status': 'Draft',
          'timestamp': createdAt,
          'note': 'Draft PO dibuat.',
        });

        // 2. Submitted — if status is beyond draft
        if (rawStatus != 'draft') {
          timeline.add({
            'status': 'Submitted',
            'timestamp': updatedAt,
            'note': 'PO diajukan untuk review.',
          });
        }

        // 3. Approved — if approved or received
        if (rawStatus == 'approved' || rawStatus == 'received') {
          timeline.add({
            'status': 'Approved',
            'timestamp': approvedAt,
            'note': 'PO disetujui oleh User #$approvedBy.',
          });
        }

        // 4. Rejected
        if (rawStatus == 'rejected') {
          timeline.add({
            'status': 'Rejected',
            'timestamp': approvedAt,
            'note': 'PO ditolak oleh User #$approvedBy. Alasan: $rejectionReason',
          });
        }

        // 5. Received
        if (rawStatus == 'received') {
          timeline.add({
            'status': 'Received',
            'timestamp': tanggalPengiriman,
            'note': 'Barang telah diterima di cabang.',
          });
        }

        // 6. Cancelled
        if (rawStatus == 'cancelled') {
          timeline.add({
            'status': 'Cancelled',
            'timestamp': updatedAt,
            'note': 'PO dibatalkan.',
          });
        }

        poData['timeline'] = timeline;

        return PurchaseOrder.fromJson(poData);
      }
      throw Exception('Purchase Order tidak ditemukan');
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat detail Purchase Order'));
    }
  }

  Future<PurchaseOrder> create(Map<String, dynamic> poData) async {
    try {
      // Step 1: Create PO Header (Draft status)
      final headerPayload = {
        'branch_id': poData['branchId'] != null ? int.tryParse(poData['branchId'].toString()) : 1,
        'vendor_id': poData['vendorId'] != null ? int.tryParse(poData['vendorId'].toString()) : null,
        'tanggal_po': poData['tanggal_po'] ?? DateTime.now().toIso8601String().split('T')[0],
        'tanggal_dibutuhkan': poData['tanggal_dibutuhkan'],
        'catatan': poData['catatan'] ?? '',
      };

      final response = await _client.dio.post('/api/purchasing/purchase-orders', data: headerPayload);
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Gagal membuat header Purchase Order');
      }

      final createdPo = response.data['data'] ?? response.data;
      final int poId = createdPo['id'];

      // Step 2: Set items list sequentially
      final List rawItems = poData['items'] as List? ?? [];
      final itemsPayload = {
        'items': rawItems.map((item) => {
          'item_id': int.tryParse(item['itemId'].toString()),
          'quantity': double.tryParse(item['qty'].toString()),
          'unit_price': double.tryParse(item['price'].toString()),
          'notes': item['notes'] ?? '',
        }).toList()
      };

      final itemsResponse = await _client.dio.put('/api/purchasing/purchase-orders/$poId/items', data: itemsPayload);
      if (itemsResponse.statusCode != 200) {
        throw Exception('Gagal menyimpan items Purchase Order');
      }

      return await getById(poId);
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal membuat Purchase Order'));
    }
  }

  Future<PurchaseOrder> update(int id, Map<String, dynamic> poData) async {
    try {
      final List rawItems = poData['items'] as List? ?? [];
      final itemsPayload = {
        'items': rawItems.map((item) => {
          'item_id': int.tryParse(item['itemId'].toString()),
          'quantity': double.tryParse(item['qty'].toString()),
          'unit_price': double.tryParse(item['price'].toString()),
          'notes': item['notes'] ?? '',
        }).toList()
      };

      final response = await _client.dio.put('/api/purchasing/purchase-orders/$id/items', data: itemsPayload);
      if (response.statusCode != 200) {
        throw Exception('Gagal memperbarui items Purchase Order');
      }

      return await getById(id);
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memperbarui Purchase Order'));
    }
  }

  Future<PurchaseOrder> submit(int id) async {
    try {
      final response = await _client.dio.patch('/api/purchasing/purchase-orders/$id/submit');
      if (response.statusCode == 200) {
        return await getById(id);
      }
      throw Exception('Gagal mengajukan Purchase Order');
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal mengajukan Purchase Order'));
    }
  }

  Future<PurchaseOrder> approve(int id) async {
    try {
      final response = await _client.dio.patch('/api/purchasing/purchase-orders/$id/approve');
      if (response.statusCode == 200) {
        return await getById(id);
      }
      throw Exception('Gagal menyetujui Purchase Order');
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal menyetujui Purchase Order'));
    }
  }

  Future<PurchaseOrder> reject(int id, String reason) async {
    try {
      final response = await _client.dio.patch(
        '/api/purchasing/purchase-orders/$id/reject',
        data: {'rejection_reason': reason},
      );
      if (response.statusCode == 200) {
        return await getById(id);
      }
      throw Exception('Gagal menolak Purchase Order');
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal menolak Purchase Order'));
    }
  }

  Future<PurchaseOrder> receive(int id, String tanggalPengiriman) async {
    try {
      final response = await _client.dio.patch(
        '/api/purchasing/purchase-orders/$id/receive',
        data: {'tanggal_pengiriman': tanggalPengiriman},
      );
      if (response.statusCode == 200) {
        return await getById(id);
      }
      throw Exception('Gagal menerima Purchase Order');
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal menerima Purchase Order'));
    }
  }

  Future<PurchaseOrder> cancel(int id) async {
    try {
      final response = await _client.dio.patch('/api/purchasing/purchase-orders/$id/cancel');
      if (response.statusCode == 200) {
        return await getById(id);
      }
      throw Exception('Gagal membatalkan Purchase Order');
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal membatalkan Purchase Order'));
    }
  }
}
