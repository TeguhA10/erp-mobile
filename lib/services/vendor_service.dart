import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/vendor.dart';

class VendorService {
  final ApiClient _client = ApiClient();

  Future<Map<String, dynamic>> getAll({
    int? page,
    int? limit,
    String? search,
    String? status,
  }) async {
    try {
      final Map<String, dynamic> query = {};
      if (page != null) query['page'] = page;
      if (limit != null) query['limit'] = limit;
      if (search != null && search.isNotEmpty) query['search'] = search;
      if (status != null && status.isNotEmpty) {
        query['is_active'] = status == 'active' ? '1' : '0';
      }

      final response = await _client.dio.get('/api/purchasing/vendors', queryParameters: query);
      if (response.statusCode == 200) {
        final List rawVendors = response.data is List
            ? response.data
            : (response.data['data'] ?? response.data ?? []);
        final Map<String, dynamic> rawMeta = (response.data is Map && response.data['meta'] != null)
            ? response.data['meta']
            : {
                'page': 1,
                'limit': 10,
                'total': rawVendors.length,
                'total_pages': 1,
              };

        final List<Vendor> mapped = rawVendors.map((e) => Vendor.fromJson(e as Map<String, dynamic>)).toList();
        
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
      return {'data': <Vendor>[], 'meta': {'page': 1, 'limit': 10, 'total': 0, 'totalPages': 1}};
    } on DioException catch (e) {
      throw Exception(_friendlyError(e, 'memuat vendor'));
    } catch (e) {
      throw Exception('Gagal memuat vendor: $e');
    }
  }

  Future<Vendor> getById(int id) async {
    try {
      final response = await _client.dio.get('/api/purchasing/vendors/$id');
      if (response.statusCode == 200) {
        final Map<String, dynamic> vendorData = response.data['data'] ?? response.data;

        // Fetch purchase history (matching vendorService.js)
        List<Map<String, dynamic>> history = [];
        try {
          final historyRes = await _client.dio.get('/api/purchasing/vendors/$id/purchase-history');
          if (historyRes.statusCode == 200) {
            final List rawHistory = historyRes.data is List ? historyRes.data : (historyRes.data['data'] ?? []);
            history = rawHistory.map((po) {
              final status = po['status'] as String;
              final formattedStatus = status.isNotEmpty 
                  ? '${status[0].toUpperCase()}${status.substring(1).toLowerCase()}'
                  : '';
              
              return {
                'id': po['id'],
                'poNumber': po['po_number'],
                'createdAt': po['created_at'] ?? po['tanggal_po'],
                'totalAmount': double.tryParse(po['total_amount'].toString()) ?? 0.0,
                'status': formattedStatus,
                'branchName': po['branch_name'] ?? 'Unknown Branch',
              };
            }).toList();
          }
        } catch (e) {
          // ignore history fetch error
        }

        // Attach history to vendor JSON
        vendorData['poHistory'] = history;
        return Vendor.fromJson(vendorData);
      }
      throw Exception('Vendor tidak ditemukan');
    } catch (e) {
      throw Exception('Gagal memuat detail vendor: $e');
    }
  }

  Future<Vendor> create(Map<String, dynamic> vendorData) async {
    try {
      final parsedContact = _parseContact(vendorData['contact'] as String);
      final payload = {
        'name': vendorData['name'],
        'code': (vendorData['code'] as String).toUpperCase(),
        'contact_person': parsedContact['contact_person'],
        'phone': parsedContact['phone'],
        'email': vendorData['email'] ?? 'info@vendor.co.id',
        'address': vendorData['address'] ?? '-',
        'npwp': vendorData['npwp'] ?? '00.000.000.0-000.000',
        'payment_term_days': vendorData['paymentTermDays'] != null ? int.tryParse(vendorData['paymentTermDays'].toString()) : 30,
        'is_active': vendorData['active'] ?? true,
      };

      final response = await _client.dio.post('/api/purchasing/vendors', data: payload);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data['data'] ?? response.data;
        return Vendor.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Gagal membuat vendor');
    } on DioException catch (e) {
      final errorMsg = e.response?.data['message'] ?? 'Gagal membuat vendor';
      throw Exception(errorMsg);
    }
  }

  Future<Vendor> update(int id, Map<String, dynamic> vendorData) async {
    try {
      final parsedContact = _parseContact(vendorData['contact'] as String);
      final payload = {
        'name': vendorData['name'],
        'code': (vendorData['code'] as String).toUpperCase(),
        'contact_person': parsedContact['contact_person'],
        'phone': parsedContact['phone'],
        'email': vendorData['email'] ?? 'info@vendor.co.id',
        'address': vendorData['address'] ?? '-',
        'npwp': vendorData['npwp'] ?? '00.000.000.0-000.000',
        'payment_term_days': vendorData['paymentTermDays'] != null ? int.tryParse(vendorData['paymentTermDays'].toString()) : 30,
        'is_active': vendorData['active'] ?? true,
      };

      final response = await _client.dio.put('/api/purchasing/vendors/$id', data: payload);
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        return Vendor.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Gagal memperbarui vendor');
    } on DioException catch (e) {
      final errorMsg = e.response?.data['message'] ?? 'Gagal memperbarui vendor';
      throw Exception(errorMsg);
    }
  }

  Future<void> delete(int id) async {
    try {
      final response = await _client.dio.patch('/api/purchasing/vendors/$id/deactivate');
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Gagal menonaktifkan vendor');
      }
    } on DioException catch (e) {
      final errorMsg = e.response?.data['message'] ?? 'Gagal menonaktifkan vendor';
      throw Exception(errorMsg);
    }
  }

  // Helper matching vendorService.js parseContact regex
  Map<String, String> _parseContact(String contact) {
    if (contact.isEmpty) return {'contact_person': '-', 'phone': '-'};
    
    final regExp = RegExp(r'(.*?)\s*\((.*?)\)');
    final match = regExp.firstMatch(contact);
    if (match != null) {
      return {
        'contact_person': match.group(1)!.trim(),
        'phone': match.group(2)!.trim(),
      };
    }
    return {
      'contact_person': contact,
      'phone': '-',
    };
  }

  /// Translates DioException into user-friendly error messages
  String _friendlyError(DioException e, String action) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Koneksi ke server timeout. Silakan coba lagi.';
      case DioExceptionType.connectionError:
        return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode ?? 0;
        final serverMsg = e.response?.data is Map
            ? (e.response?.data['message'] ?? '')
            : '';
        if (statusCode == 401) return 'Sesi Anda telah habis. Silakan login ulang.';
        if (statusCode == 403) return 'Anda tidak memiliki izin untuk $action.';
        if (statusCode == 404) return 'Data tidak ditemukan di server.';
        if (serverMsg.isNotEmpty) return serverMsg;
        return 'Server error ($statusCode). Silakan coba lagi.';
      case DioExceptionType.cancel:
        return 'Permintaan dibatalkan.';
      default:
        return 'Gagal $action. Silakan coba lagi.';
    }
  }
}
