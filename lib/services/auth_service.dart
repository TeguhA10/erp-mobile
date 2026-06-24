import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/user.dart';
import '../utils/error_handler.dart';

class AuthService {
  final ApiClient _client = ApiClient();

  Future<User?> login(String email, String password) async {
    try {
      final response = await _client.dio.post(
        '/api/auth/login',
        data: {'email': email, 'password': password},
      );

      if (response.statusCode == 200) {
        // Fetch user profile after successful login
        return await getProfile();
      } else {
        final errorMsg = response.data['message'] ?? 'Login failed';
        throw Exception(errorMsg);
      }
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Koneksi ke server gagal'));
    }
  }

  Future<User?> getProfile() async {
    try {
      final response = await _client.dio.get('/api/auth/me');
      if (response.statusCode == 200 && response.data != null) {
        final userData = response.data['data'] ?? response.data;
        return User.fromJson(userData as Map<String, dynamic>);
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        return null;
      }
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _client.dio.post('/api/auth/logout');
    } catch (e) {
      // Ignore errors during logout, clear local data anyway
    } finally {
      await _client.clearCredentials();
    }
  }
}
