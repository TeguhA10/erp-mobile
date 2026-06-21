import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  // Singleton Instance
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  
  late Dio dio;
  
  // Base URLs for multi-port routing in local development
  static String get _host => (!kIsWeb && Platform.isAndroid) ? '10.0.2.2' : '127.0.0.1';
  
  static final String authBaseUrl = 'http://$_host:8001';
  static final String employeeBaseUrl = 'http://$_host:8002';
  static final String purchasingBaseUrl = 'http://$_host:8003';
  
  static final String gatewayUrl = 'http://$_host:5173';
  
  static const bool useMultiPort = true;

  static Function()? onUnauthorized;

  ApiClient._internal() {
    BaseOptions options = BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      validateStatus: (status) => status != null && status < 500,
    );
    
    dio = Dio(options);
    
    // Add cookies, multi-port, and refresh interceptors
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // 1. Dynamic Routing: Resolve path to service-specific host
        _routeRequest(options);

        // 2. Cookie Injection: Read cookies from SharedPreferences and attach to headers
        final prefs = await SharedPreferences.getInstance();
        final accessToken = prefs.getString('access_token');
        final refreshToken = prefs.getString('refresh_token');

        List<String> cookies = [];
        if (accessToken != null) cookies.add('access_token=$accessToken');
        if (refreshToken != null) cookies.add('refresh_token=$refreshToken');

        if (cookies.isNotEmpty) {
          options.headers['Cookie'] = cookies.join('; ');
        }
        
        options.headers['Accept'] = 'application/json';
        options.headers['Content-Type'] = 'application/json';

        return handler.next(options);
      },
      
      onResponse: (response, handler) async {
        // 1. Cookie Capture: Look for Set-Cookie header and save tokens locally
        await _saveCookies(response.headers);
        return handler.next(response);
      },
      
      onError: (DioException error, handler) async {
        // 2. Silent Refresh: Intercept 401 and try refreshing session
        if (error.response?.statusCode == 401) {
          final requestOptions = error.requestOptions;
          
          // Avoid loop on login or refresh requests
          if (requestOptions.path.contains('/login') || requestOptions.path.contains('/refresh')) {
            return handler.next(error);
          }

          final refreshed = await _attemptTokenRefresh();
          if (refreshed) {
            // Re-execute the original request
            try {
              final response = await dio.request(
                requestOptions.path,
                data: requestOptions.data,
                queryParameters: requestOptions.queryParameters,
                options: Options(
                  method: requestOptions.method,
                  headers: requestOptions.headers,
                ),
              );
              return handler.resolve(response);
            } on DioException catch (e) {
              return handler.next(e);
            }
          } else {
            // Refresh failed, notify app state to logout / redirect to login
            if (onUnauthorized != null) {
              onUnauthorized!();
            }
          }
        }
        return handler.next(error);
      },
    ));
  }

  // Rewrite paths to map directly to microservices in local development
  void _routeRequest(RequestOptions options) {
    if (!useMultiPort) {
      options.baseUrl = gatewayUrl;
      return;
    }

    final path = options.path;
    if (path.startsWith('/api/auth')) {
      options.baseUrl = authBaseUrl;
      options.path = path.replaceFirst('/api/auth', '/api');
    } else if (path.startsWith('/api/employee')) {
      options.baseUrl = employeeBaseUrl;
      options.path = path.replaceFirst('/api/employee', '/api');
    } else if (path.startsWith('/api/purchasing')) {
      options.baseUrl = purchasingBaseUrl;
      options.path = path.replaceFirst('/api/purchasing', '/api');
    }
  }

  // Parse and save access_token and refresh_token from cookies
  Future<void> _saveCookies(Headers headers) async {
    final setCookieHeader = headers['set-cookie'];
    if (setCookieHeader == null || setCookieHeader.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    for (var cookieStr in setCookieHeader) {
      final parts = cookieStr.split(';');
      if (parts.isEmpty) continue;
      
      final firstPart = parts[0].trim();
      final eqIndex = firstPart.indexOf('=');
      if (eqIndex == -1) continue;

      final key = firstPart.substring(0, eqIndex);
      final value = firstPart.substring(eqIndex + 1);

      if (key == 'access_token') {
        await prefs.setString('access_token', value);
      } else if (key == 'refresh_token') {
        await prefs.setString('refresh_token', value);
      }
    }
  }

  // Refresh token request implementation
  Future<bool> _attemptTokenRefresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString('refresh_token');
      if (refreshToken == null) return false;

      // Create a standalone Dio instance to avoid interceptor recursion
      final refreshDio = Dio(BaseOptions(
        baseUrl: useMultiPort ? authBaseUrl : gatewayUrl,
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
      ));

      final response = await refreshDio.post(
        useMultiPort ? '/api/refresh' : '/api/auth/refresh',
        options: Options(
          headers: {
            'Cookie': 'refresh_token=$refreshToken',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        // Save the cookies returned in this response
        await _saveCookies(response.headers);
        return true;
      }
    } catch (e) {
      // Refresh error
    }
    
    // Clear credentials on failure
    await clearCredentials();
    return false;
  }

  Future<void> clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user_profile');
  }
}
