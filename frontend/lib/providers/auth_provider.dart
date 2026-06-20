import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId: kIsWeb ? null : '1094552531492-g5obnt2emoodetsh7g0in5joefkme7v6.apps.googleusercontent.com',
  );

  Map<String, dynamic>? _user;
  bool _isLoading = false;
  String? _errorMessage;

  Map<String, dynamic>? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  // Auto Login Check
  Future<bool> tryAutoLogin() async {
    final token = await _apiService.getAccessToken();
    if (token == null) {
      // No token at all — not logged in
      _user = null;
      return false;
    }

    try {
      final response = await _apiService.get('/api/auth/me');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final userData = body['data'];
          String? avatarUrl = userData['profile']?['avatarUrl'];
          _user = {
            'id': userData['id'].toString(),
            'name': userData['name'],
            'email': userData['email'],
            'role': userData['role'],
            'avatarUrl': avatarUrl,
          };
          await _apiService.saveUserData(_user!);
          notifyListeners();
          return true;
        }
      } else if (response.statusCode == 401) {
        // Server explicitly rejected — token invalid/expired and refresh failed
        await _apiService.clearAuthData();
        _user = null;
        return false;
      }
    } catch (_) {
      // Network error (no connection, backend offline, etc.)
      // Fall through to cached user data so we don't force re-login
    }

    // Offline fallback: use locally saved user data if it exists
    final cachedUser = await _apiService.getUserData();
    if (cachedUser != null) {
      _user = cachedUser;
      notifyListeners();
      return true;
    }

    _user = null;
    return false;
  }

  // Manual Login
  Future<Map<String, dynamic>?> login(String email, String password) async {
    _setLoading(true);
    _setError(null);

    try {
      final response = await _apiService.post('/api/auth/login', {
        'email': email,
        'password': password,
      }, requireAuth: false);

      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        if (body['requiresVerification'] == true) {
          _setLoading(false);
          return {'requiresVerification': true, 'email': body['data']['email']};
        }

        final data = body['data'];
        await _apiService.saveTokens(data['accessToken'], data['refreshToken']);
        
        _user = {
          'id': data['user']['id'].toString(),
          'name': data['user']['name'],
          'email': data['user']['email'],
          'role': data['user']['role'],
          'avatarUrl': data['user']['avatarUrl'],
        };
        await _apiService.saveUserData(_user!);
        
        _setLoading(false);
        return {'success': true};
      } else {
        _setError(body['message'] ?? 'Login failed');
      }
    } catch (e) {
      _setError('Connection error: $e');
    }

    _setLoading(false);
    return null;
  }

  // Register
  Future<bool> register(String name, String email, String password) async {
    _setLoading(true);
    _setError(null);

    try {
      final response = await _apiService.post('/api/auth/register', {
        'name': name,
        'email': email,
        'password': password,
      }, requireAuth: false);

      final body = jsonDecode(response.body);
      if (response.statusCode == 201) {
        _setLoading(false);
        return true;
      } else {
        _setError(body['message'] ?? 'Registration failed');
      }
    } catch (e) {
      _setError('Connection error: $e');
    }

    _setLoading(false);
    return false;
  }

  // Verify OTP
  Future<bool> verifyOtp(String email, String code) async {
    _setLoading(true);
    _setError(null);

    try {
      final response = await _apiService.post('/api/auth/verify-otp', {
        'email': email,
        'code': code,
      }, requireAuth: false);

      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final data = body['data'];
        await _apiService.saveTokens(data['accessToken'], data['refreshToken']);

        _user = {
          'id': data['user']['id'].toString(),
          'name': data['user']['name'],
          'email': data['user']['email'],
          'role': data['user']['role'],
          'avatarUrl': data['user']['avatarUrl'],
        };
        await _apiService.saveUserData(_user!);

        _setLoading(false);
        return true;
      } else {
        _setError(body['message'] ?? 'Invalid OTP code');
      }
    } catch (e) {
      _setError('Connection error: $e');
    }

    _setLoading(false);
    return false;
  }

  // Google Login via real GoogleSignIn plugin
  Future<bool> googleLogin() async {
    _setLoading(true);
    _setError(null);

    try {
      try {
        await _googleSignIn.signOut();
      } catch (_) {}

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        _setLoading(false);
        return false;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        _setError('Failed to obtain Google ID Token.');
        _setLoading(false);
        return false;
      }

      final response = await _apiService.post('/api/auth/google', {
        'idToken': idToken,
      }, requireAuth: false);

      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final data = body['data'];
        await _apiService.saveTokens(data['accessToken'], data['refreshToken']);

        _user = {
          'id': data['user']['id'].toString(),
          'name': data['user']['name'],
          'email': data['user']['email'],
          'role': data['user']['role'],
          'avatarUrl': data['user']['avatarUrl'],
        };
        await _apiService.saveUserData(_user!);

        _setLoading(false);
        return true;
      } else {
        _setError(body['message'] ?? 'Google verification failed');
      }
    } catch (e) {
      _setError('Google Sign-In error: $e\n\nEnsure SHA-1 key is registered in Firebase Console!');
    }

    _setLoading(false);
    return false;
  }

  // Update Profile Name
  Future<bool> updateProfileName(String newName) async {
    if (_user == null) return false;
    _setLoading(true);
    _setError(null);

    try {
      final response = await _apiService.patch('/api/auth/profile', {
        'name': newName,
      });

      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final userData = body['data'];
        String? avatarUrl = userData['profile']?['avatarUrl'];
        _user = {
          'id': userData['id'].toString(),
          'name': userData['name'],
          'email': userData['email'],
          'role': userData['role'],
          'avatarUrl': avatarUrl,
        };
        await _apiService.saveUserData(_user!);
        _setLoading(false);
        return true;
      } else {
        _setError(body['message'] ?? 'Profile update failed');
      }
    } catch (e) {
      _setError('Connection error: $e');
    }

    _setLoading(false);
    return false;
  }

  // Update Profile Avatar
  Future<bool> updateProfileAvatar(String localFilePath) async {
    if (_user == null) return false;
    _setLoading(true);
    _setError(null);

    try {
      // 1. Upload to /api/upload/profile
      final uploadResponse = await _apiService.uploadMultipart(
        '/api/upload/profile',
        localFilePath,
      );

      final uploadBody = jsonDecode(uploadResponse.body);
      if (uploadResponse.statusCode == 200) {
        final uploadedUrl = uploadBody['data']['url'];

        // 2. Patch to /api/auth/profile
        final profileResponse = await _apiService.patch('/api/auth/profile', {
          'avatarUrl': uploadedUrl,
        });

        final profileBody = jsonDecode(profileResponse.body);
        if (profileResponse.statusCode == 200) {
          final userData = profileBody['data'];
          String? avatarUrl = userData['profile']?['avatarUrl'];
          _user = {
            'id': userData['id'].toString(),
            'name': userData['name'],
            'email': userData['email'],
            'role': userData['role'],
            'avatarUrl': avatarUrl,
          };
          await _apiService.saveUserData(_user!);
          _setLoading(false);
          return true;
        } else {
          _setError(profileBody['message'] ?? 'Profile patch failed');
        }
      } else {
        _setError(uploadBody['message'] ?? 'Avatar upload failed');
      }
    } catch (e) {
      _setError('Connection error: $e');
    }

    _setLoading(false);
    return false;
  }

  // Forgot Password (Request OTP)
  Future<bool> forgotPassword(String email) async {
    _setLoading(true);
    _setError(null);

    try {
      final response = await _apiService.post('/api/auth/forgot-password', {
        'email': email,
      }, requireAuth: false);

      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        _setLoading(false);
        return true;
      } else {
        _setError(body['message'] ?? 'Forgot password request failed.');
      }
    } catch (e) {
      _setError('Connection error: $e');
    }

    _setLoading(false);
    return false;
  }

  // Verify Reset OTP
  Future<bool> verifyResetOtp(String email, String code) async {
    _setLoading(true);
    _setError(null);

    try {
      final response = await _apiService.post('/api/auth/verify-reset-otp', {
        'email': email,
        'code': code,
      }, requireAuth: false);

      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        _setLoading(false);
        return true;
      } else {
        _setError(body['message'] ?? 'Verification failed. Invalid code.');
      }
    } catch (e) {
      _setError('Connection error: $e');
    }

    _setLoading(false);
    return false;
  }

  // Reset Password with OTP
  Future<bool> resetPassword(String email, String code, String newPassword) async {
    _setLoading(true);
    _setError(null);

    try {
      final response = await _apiService.post('/api/auth/reset-password', {
        'email': email,
        'code': code,
        'newPassword': newPassword,
      }, requireAuth: false);

      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        _setLoading(false);
        return true;
      } else {
        _setError(body['message'] ?? 'Reset password failed.');
      }
    } catch (e) {
      _setError('Connection error: $e');
    }

    _setLoading(false);
    return false;
  }

  // Change Password
  Future<bool> changePassword(String currentPassword, String newPassword) async {
    _setLoading(true);
    _setError(null);

    try {
      final response = await _apiService.patch('/api/auth/change-password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });

      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        _setLoading(false);
        return true;
      } else {
        _setError(body['message'] ?? 'Change password failed');
      }
    } catch (e) {
      _setError('Connection error: $e');
    }

    _setLoading(false);
    return false;
  }

  // Logout
  Future<void> logout() async {
    try {
      final rToken = await _apiService.getRefreshToken();
      if (rToken != null) {
        await _apiService.post('/api/auth/logout', {
          'refreshToken': rToken,
        }, requireAuth: false);
      }
    } catch (_) {}

    await _apiService.clearAuthData();
    _user = null;
    notifyListeners();
  }

  // Withdraw / Delete Account
  Future<bool> withdrawAccount() async {
    _setLoading(true);
    _setError(null);

    try {
      final response = await _apiService.delete('/api/auth/withdraw');
      if (response.statusCode == 200) {
        await _apiService.clearAuthData();
        _user = null;
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        final body = jsonDecode(response.body);
        _setError(body['message'] ?? 'Failed to delete account');
      }
    } catch (e) {
      _setError('Connection error: $e');
    }

    _setLoading(false);
    return false;
  }
}



