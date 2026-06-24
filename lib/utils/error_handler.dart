import 'package:dio/dio.dart';

/// Custom exception that does not prepend "Exception: " in its toString()
class AppException implements Exception {
  final String message;
  AppException(this.message);

  @override
  String toString() => message;
}

class ErrorHandler {
  /// Translates error or [DioException] to user-friendly Indonesian messages
  static String getFriendlyMessage(Object error, {String? fallback}) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Permintaan memakan waktu terlalu lama. Silakan coba kembali.';
        
        case DioExceptionType.connectionError:
          return 'Kami tidak dapat terhubung ke server. Periksa koneksi internet Anda atau coba lagi nanti.';
          
        case DioExceptionType.badResponse:
          final statusCode = error.response?.statusCode ?? 0;
          final serverData = error.response?.data;
          
          if (statusCode == 401) {
            return 'Sesi Anda telah berakhir. Silakan login kembali.';
          }
          if (statusCode == 403) {
            return 'Anda tidak memiliki izin untuk melakukan tindakan ini.';
          }
          
          // Server down (5xx)
          if (statusCode >= 500) {
            return 'Layanan sedang mengalami gangguan. Silakan coba beberapa saat lagi.';
          }
          
          // Read server-returned message if available
          if (serverData is Map) {
            final message = serverData['message'] ?? serverData['error'];
            if (message != null && message.toString().isNotEmpty) {
              return message.toString();
            }
          }
          return fallback ?? 'Terjadi kesalahan sistem ($statusCode). Silakan coba lagi.';
          
        case DioExceptionType.cancel:
          return 'Permintaan dibatalkan.';
          
        case DioExceptionType.unknown:
        default:
          final errorStr = error.toString().toLowerCase();
          if (errorStr.contains('socketexception') || 
              errorStr.contains('network_unreachable') || 
              errorStr.contains('failed to host') ||
              errorStr.contains('handshake') ||
              errorStr.contains('os error 101') ||
              errorStr.contains('os error 100')) {
            return 'Tidak ada koneksi internet. Periksa jaringan Anda.';
          }
          return fallback ?? 'Terjadi kesalahan jaringan. Silakan coba beberapa saat lagi.';
      }
    }
    
    final errorStr = error.toString().toLowerCase();
    if (errorStr.contains('socketexception') || 
        errorStr.contains('network_unreachable') || 
        errorStr.contains('failed to host') ||
        errorStr.contains('handshake')) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda.';
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}
