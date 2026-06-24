import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/position.dart';
import '../utils/error_handler.dart';

class PositionService {
  final ApiClient _client = ApiClient();

  Future<List<Position>> getAll() async {
    try {
      final response = await _client.dio.get('/api/employee/positions');
      if (response.statusCode == 200) {
        final List rawList = response.data is List ? response.data : (response.data['data'] ?? []);
        return rawList.map((e) => Position.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat jabatan'));
    }
  }

  Future<Position> getById(int id) async {
    try {
      final response = await _client.dio.get('/api/employee/positions/$id');
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        return Position.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Jabatan tidak ditemukan');
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat detail jabatan'));
    }
  }

  Future<List<Position>> getTree() async {
    try {
      final response = await _client.dio.get('/api/employee/positions', queryParameters: {'tree': '1'});
      if (response.statusCode == 200) {
        final List rawList = response.data is List ? response.data : (response.data['data'] ?? []);
        return rawList.map((e) => Position.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat pohon jabatan'));
    }
  }

  Future<Position> create(Map<String, dynamic> positionData) async {
    try {
      final parentId = positionData['parentId'] != null ? int.tryParse(positionData['parentId'].toString()) : null;
      final derived = await _deriveDivisionAndLevel(positionData['name'] as String, parentId);

      final payload = {
        'name': positionData['name'],
        'level': derived['level'],
        'division': derived['division'],
        'parent_position_id': parentId,
        'branch_id': positionData['branchId'] != null ? int.tryParse(positionData['branchId'].toString()) : 1,
      };

      final response = await _client.dio.post('/api/employee/positions', data: payload);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data['data'] ?? response.data;
        return Position.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Gagal membuat jabatan');
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal membuat jabatan'));
    }
  }

  Future<Position> update(int id, Map<String, dynamic> positionData) async {
    try {
      final parentId = positionData['parentId'] != null ? int.tryParse(positionData['parentId'].toString()) : null;
      final derived = await _deriveDivisionAndLevel(positionData['name'] as String, parentId);

      final payload = {
        'name': positionData['name'],
        'level': derived['level'],
        'division': derived['division'],
        'parent_position_id': parentId,
        'branch_id': positionData['branchId'] != null ? int.tryParse(positionData['branchId'].toString()) : 1,
      };

      final response = await _client.dio.put('/api/employee/positions/$id', data: payload);
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        return Position.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Gagal memperbarui jabatan');
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memperbarui jabatan'));
    }
  }

  Future<void> delete(int id) async {
    try {
      final response = await _client.dio.delete('/api/employee/positions/$id');
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Gagal menghapus jabatan');
      }
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal menghapus jabatan'));
    }
  }

  // Helper function to derive division and level based on position name and parent (matching positionService.js)
  Future<Map<String, dynamic>> _deriveDivisionAndLevel(String name, int? parentId) async {
    String division = 'Information Technology';
    final lower = name.toLowerCase();
    
    if (lower.contains('hr') || lower.contains('recruitment') || lower.contains('people') || lower.contains('sumber daya')) {
      division = 'Human Resources';
    } else if (lower.contains('purchasing') || lower.contains('logistics') || lower.contains('vendor') || lower.contains('pengadaan')) {
      division = 'Purchasing & Logistics';
    } else if (lower.contains('finance') || lower.contains('account') || lower.contains('tax') || lower.contains('keuangan')) {
      division = 'Finance & Accounting';
    } else if (lower.contains('executive') || lower.contains('chief') || lower.contains('director') || lower.contains('direktur')) {
      division = 'Executive Suite';
    }

    int level = 4; // default to Staff
    if (parentId != null) {
      try {
        final parent = await getById(parentId);
        level = (parent.level + 1).clamp(1, 4);
      } catch (e) {
        // ignore
      }
    } else {
      if (lower.contains('director') || lower.contains('chief') || lower.contains('president') || lower.contains('ceo') || lower.contains('direktur')) {
        level = 1;
      } else if (lower.contains('manager') || lower.contains('manajer')) {
        level = 2;
      } else if (lower.contains('supervisor') || lower.contains('spv')) {
        level = 3;
      }
    }

    return {'division': division, 'level': level};
  }
}
