import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String get baseUrl {
    if (kIsWeb) return 'http://localhost:3000';
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:3000';
    } catch (_) {}
    return 'http://127.0.0.1:3000';
  }

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userKey = 'user_data';

  Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_accessTokenKey);
  }

  Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshTokenKey);
  }

  Future<void> saveTokens(String accessToken, String refreshToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, accessToken);
    await prefs.setString(_refreshTokenKey, refreshToken);
  }

  Future<void> saveUserData(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(userData));
  }

  Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString(_userKey);
    if (userStr == null) return null;
    try {
      return jsonDecode(userStr) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userKey);
  }

  Future<Map<String, String>> _getHeaders({bool requireAuth = true}) async {
    final headers = {'Content-Type': 'application/json'};
    if (requireAuth) {
      final token = await getAccessToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<http.Response> get(String path, {bool requireAuth = true}) async {
    return _requestWithRetry(() async {
      final url = Uri.parse('$baseUrl$path');
      final headers = await _getHeaders(requireAuth: requireAuth);
      return http.get(url, headers: headers);
    }, requireAuth);
  }

  Future<http.Response> post(String path, Map<String, dynamic> body, {bool requireAuth = true}) async {
    return _requestWithRetry(() async {
      final url = Uri.parse('$baseUrl$path');
      final headers = await _getHeaders(requireAuth: requireAuth);
      return http.post(url, headers: headers, body: jsonEncode(body));
    }, requireAuth);
  }

  Future<http.Response> put(String path, Map<String, dynamic> body, {bool requireAuth = true}) async {
    return _requestWithRetry(() async {
      final url = Uri.parse('$baseUrl$path');
      final headers = await _getHeaders(requireAuth: requireAuth);
      return http.put(url, headers: headers, body: jsonEncode(body));
    }, requireAuth);
  }

  Future<http.Response> patch(String path, Map<String, dynamic> body, {bool requireAuth = true}) async {
    return _requestWithRetry(() async {
      final url = Uri.parse('$baseUrl$path');
      final headers = await _getHeaders(requireAuth: requireAuth);
      return http.patch(url, headers: headers, body: jsonEncode(body));
    }, requireAuth);
  }

  Future<http.Response> delete(String path, {bool requireAuth = true}) async {
    return _requestWithRetry(() async {
      final url = Uri.parse('$baseUrl$path');
      final headers = await _getHeaders(requireAuth: requireAuth);
      return http.delete(url, headers: headers);
    }, requireAuth);
  }

  // Handle profile image upload multipart request
  Future<http.Response> uploadMultipart(
    String path,
    String filePath, {
    String fieldName = 'image',
    bool requireAuth = true,
  }) async {
    final url = Uri.parse('$baseUrl$path');
    final request = http.MultipartRequest('POST', url);

    if (requireAuth) {
      final token = await getAccessToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
    }

    // Detect content type from extension, default to image/jpeg for Android temp files
    final ext = filePath.split('.').last.toLowerCase();
    final mimeType = switch (ext) {
      'png'  => 'image/png',
      'gif'  => 'image/gif',
      'webp' => 'image/webp',
      _      => 'image/jpeg',  // jpeg / jpg / unknown temp files
    };

    request.files.add(await http.MultipartFile.fromPath(
      fieldName,
      filePath,
      contentType: MediaType.parse(mimeType),
    ));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 401 && requireAuth) {
      // Retry once if token refresh works
      final refreshed = await _refreshToken();
      if (refreshed) {
        final retryRequest = http.MultipartRequest('POST', url);
        final token = await getAccessToken();
        if (token != null) {
          retryRequest.headers['Authorization'] = 'Bearer $token';
        }
        retryRequest.files.add(await http.MultipartFile.fromPath(
          fieldName,
          filePath,
          contentType: MediaType.parse(mimeType),
        ));
        final retryStreamedResponse = await retryRequest.send();
        return http.Response.fromStream(retryStreamedResponse);
      }
    }

    return response;
  }

  // Request wrapper that auto-refreshes token on 401
  Future<http.Response> _requestWithRetry(
    Future<http.Response> Function() requestFn,
    bool requireAuth,
  ) async {
    final response = await requestFn();
    if (response.statusCode == 401 && requireAuth) {
      final refreshed = await _refreshToken();
      if (refreshed) {
        // Retry the request with the new token
        return requestFn();
      }
    }
    return response;
  }

  Future<bool> _refreshToken() async {
    try {
      final rToken = await getRefreshToken();
      if (rToken == null) return false;

      final url = Uri.parse('$baseUrl/api/auth/refresh');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': rToken}),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final data = body['data'];
          await saveTokens(data['accessToken'], data['refreshToken'] ?? rToken);
          return true;
        }
      }
    } catch (_) {}
    
    // Refresh failed or error occurred, clear auth so user is prompted to sign in again
    await clearAuthData();
    return false;
  }
}
