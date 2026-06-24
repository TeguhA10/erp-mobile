import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/api_client.dart';
import '../utils/error_handler.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  
  User? _user;
  bool _isLoading = true;
  String? _errorMessage;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  AuthProvider() {
    _initAuth();
  }

  Future<void> _initAuth() async {
    // Listen to API client unauthorized events to trigger clean logout
    ApiClient.onUnauthorized = () {
      _handleUnauthorized();
    };

    try {
      final prefs = await SharedPreferences.getInstance();
      final localProfile = prefs.getString('user_profile');
      
      if (localProfile != null) {
        _user = User.fromJson(jsonDecode(localProfile) as Map<String, dynamic>);
        notifyListeners();
      }

      // Validate session with live profile check
      final freshProfile = await _authService.getProfile();
      if (freshProfile != null) {
        _user = freshProfile;
        await prefs.setString('user_profile', jsonEncode(freshProfile.toJson()));
      } else {
        _user = null;
        await prefs.remove('user_profile');
      }
    } catch (e) {
      _user = null;
      _errorMessage = ErrorHandler.getFriendlyMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clears the currently stored error message and notifies listeners to rebuild the UI.
  void clearErrorMessage() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loggedInUser = await _authService.login(email, password);
      if (loggedInUser != null) {
        _user = loggedInUser;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_profile', jsonEncode(loggedInUser.toJson()));
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _errorMessage = 'Gagal memuat profil setelah login';
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      _user = null;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      await _authService.logout();
    } catch (e) {
      // ignore
    } finally {
      _user = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  void _handleUnauthorized() async {
    _user = null;
    _errorMessage = 'Sesi Anda telah berakhir. Silakan login kembali.';
    notifyListeners();
  }
}
