import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/user.dart';
import '../utils/error_handler.dart';

class UserService {
  final ApiClient _client = ApiClient();

  Future<List<User>> getAll() async {
    try {
      final response = await _client.dio.get('/api/auth/users');
      if (response.statusCode == 200) {
        final List rawList = response.data['data'] ?? response.data ?? [];
        return rawList.map((e) => User.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat daftar user'));
    }
  }

  Future<User> create(Map<String, dynamic> userData) async {
    try {
      final payload = {
        'name': userData['name'],
        'email': userData['email'],
        'password': userData['password'] ?? 'password123',
        'role': userData['roleId'],
        'branch_id': userData['branchId'] != null ? int.tryParse(userData['branchId'].toString()) : null,
        'is_active': true,
      };

      final response = await _client.dio.post('/api/auth/users', data: payload);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data['data'] ?? response.data;
        return User.fromJson(data as Map<String, dynamic>);
      }
      throw Exception(response.data['message'] ?? 'Gagal membuat user');
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal membuat user'));
    }
  }

  Future<User> update(int id, Map<String, dynamic> userData) async {
    try {
      final payload = {
        'name': userData['name'],
        'email': userData['email'],
        'role': userData['roleId'],
        'branch_id': userData['branchId'] != null ? int.tryParse(userData['branchId'].toString()) : null,
      };
      
      if (userData['password'] != null && userData['password'].toString().isNotEmpty) {
        payload['password'] = userData['password'];
      }

      final response = await _client.dio.put('/api/auth/users/$id', data: payload);
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        return User.fromJson(data as Map<String, dynamic>);
      }
      throw Exception(response.data['message'] ?? 'Gagal memperbarui user');
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memperbarui user'));
    }
  }

  Future<User> toggleActive(int id, bool currentActive) async {
    try {
      final response = await _client.dio.put('/api/auth/users/$id', data: {
        'is_active': !currentActive,
      });
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        return User.fromJson(data as Map<String, dynamic>);
      }
      throw Exception(response.data['message'] ?? 'Gagal mengubah status aktif user');
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal mengubah status aktif user'));
    }
  }
}
