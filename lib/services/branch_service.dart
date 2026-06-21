import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/branch.dart';

class BranchService {
  final ApiClient _client = ApiClient();

  Future<List<Branch>> getAll() async {
    try {
      final response = await _client.dio.get('/api/employee/branches');
      if (response.statusCode == 200) {
        final List rawList = response.data is List ? response.data : (response.data['data'] ?? []);
        return rawList.map((e) => Branch.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      throw Exception('Gagal memuat cabang: $e');
    }
  }

  Future<List<Branch>> getTree() async {
    final List<Branch> flatList = await getAll();
    return _buildBranchTree(flatList, null);
  }

  List<Branch> _buildBranchTree(List<Branch> branches, int? parentId) {
    return branches
        .where((b) => b.parentId == parentId)
        .map((b) => b.copyWith(children: _buildBranchTree(branches, b.id)))
        .toList();
  }

  Future<Branch> create(Map<String, dynamic> branchData) async {
    try {
      final payload = {
        'name': branchData['name'],
        'code': branchData['code'],
        'parent_id': branchData['parentId'] != null ? int.tryParse(branchData['parentId'].toString()) : null,
        'address': branchData['address'] ?? 'Kantor Utama',
        'is_active': true,
      };

      final response = await _client.dio.post('/api/employee/branches', data: payload);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data['data'] ?? response.data;
        return Branch.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Gagal membuat cabang');
    } on DioException catch (e) {
      final errorMsg = e.response?.data['message'] ?? 'Gagal membuat cabang';
      throw Exception(errorMsg);
    }
  }

  Future<Branch> update(int id, Map<String, dynamic> branchData) async {
    try {
      final payload = {
        'name': branchData['name'],
        'code': branchData['code'],
        'parent_id': branchData['parentId'] != null ? int.tryParse(branchData['parentId'].toString()) : null,
        'address': branchData['address'] ?? 'Kantor Utama',
        'is_active': branchData['isActive'] ?? true,
      };

      final response = await _client.dio.put('/api/employee/branches/$id', data: payload);
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        return Branch.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Gagal memperbarui cabang');
    } on DioException catch (e) {
      final errorMsg = e.response?.data['message'] ?? 'Gagal memperbarui cabang';
      throw Exception(errorMsg);
    }
  }

  Future<void> delete(int id) async {
    try {
      final response = await _client.dio.delete('/api/employee/branches/$id');
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Gagal menghapus cabang');
      }
    } on DioException catch (e) {
      final errorMsg = e.response?.data['message'] ?? 'Gagal menghapus cabang';
      throw Exception(errorMsg);
    }
  }
}
