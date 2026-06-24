import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/item.dart';
import '../utils/error_handler.dart';

class ItemService {
  final ApiClient _client = ApiClient();

  Future<Map<String, dynamic>> getAll({
    int? page,
    int? limit,
    String? search,
    String? category,
    String? status,
  }) async {
    try {
      final Map<String, dynamic> query = {};
      if (page != null) query['page'] = page;
      if (limit != null) query['limit'] = limit;
      if (search != null && search.isNotEmpty) query['search'] = search;
      if (category != null && category.isNotEmpty) query['category'] = category;
      if (status != null && status.isNotEmpty) {
        query['is_active'] = status == 'active' ? '1' : '0';
      }

      final response = await _client.dio.get('/api/purchasing/items', queryParameters: query);
      if (response.statusCode == 200) {
        final List rawItems = response.data is List
            ? response.data
            : (response.data['data'] ?? response.data ?? []);
        final Map<String, dynamic> rawMeta = (response.data is Map && response.data['meta'] != null)
            ? response.data['meta']
            : {
                'page': 1,
                'limit': 10,
                'total': rawItems.length,
                'total_pages': 1,
              };

        final List<Item> mapped = rawItems.map((e) => Item.fromJson(e as Map<String, dynamic>)).toList();
        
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
      return {'data': <Item>[], 'meta': {'page': 1, 'limit': 10, 'total': 0, 'totalPages': 1}};
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat barang'));
    }
  }

  Future<Item> getById(int id) async {
    try {
      final response = await _client.dio.get('/api/purchasing/items/$id');
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        return Item.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Barang tidak ditemukan');
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat detail barang'));
    }
  }

  Future<Item> create(Map<String, dynamic> itemData) async {
    try {
      final payload = {
        'code': (itemData['sku'] as String).toUpperCase(),
        'name': itemData['name'],
        'description': itemData['description'] ?? '',
        'category': itemData['category'] ?? 'General',
        'unit': itemData['unit'] ?? 'pcs',
        'default_vendor_id': int.tryParse(itemData['defaultVendorId'].toString()),
        'last_price': double.tryParse(itemData['lastPrice'].toString()) ?? 0.0,
        'is_active': itemData['active'] ?? true,
      };

      final response = await _client.dio.post('/api/purchasing/items', data: payload);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data['data'] ?? response.data;
        return Item.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Gagal membuat barang');
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal membuat barang'));
    }
  }

  Future<Item> update(int id, Map<String, dynamic> itemData) async {
    try {
      final payload = {
        'code': (itemData['sku'] as String).toUpperCase(),
        'name': itemData['name'],
        'description': itemData['description'] ?? '',
        'category': itemData['category'] ?? 'General',
        'unit': itemData['unit'] ?? 'pcs',
        'default_vendor_id': int.tryParse(itemData['defaultVendorId'].toString()),
        'last_price': double.tryParse(itemData['lastPrice'].toString()) ?? 0.0,
        'is_active': itemData['active'] ?? true,
      };

      final response = await _client.dio.put('/api/purchasing/items/$id', data: payload);
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        return Item.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Gagal memperbarui barang');
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memperbarui barang'));
    }
  }

  Future<void> delete(int id) async {
    try {
      final response = await _client.dio.patch('/api/purchasing/items/$id/deactivate');
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Gagal menonaktifkan barang');
      }
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal menonaktifkan barang'));
    }
  }
}
