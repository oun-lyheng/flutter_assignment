import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AddressModel {
  final String id;
  final String title;
  final String addressLine;
  final double latitude;
  final double longitude;
  final bool isDefault;

  AddressModel({
    required this.id,
    required this.title,
    required this.addressLine,
    required this.latitude,
    required this.longitude,
    required this.isDefault,
  });

  factory AddressModel.fromJson(Map<String, dynamic> json) {
    return AddressModel(
      id: json['id'].toString(),
      title: json['title'] ?? 'Home',
      addressLine: json['addressLine'] ?? '',
      latitude: double.tryParse(json['latitude']?.toString() ?? '0') ?? 0.0,
      longitude: double.tryParse(json['longitude']?.toString() ?? '0') ?? 0.0,
      isDefault: json['isDefault'] == true,
    );
  }
}

class AddressProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<AddressModel> _addresses = [];
  bool _isLoading = false;

  List<AddressModel> get addresses => _addresses;
  bool get isLoading => _isLoading;

  Future<void> fetchAddresses() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/api/addresses');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final List list = body['data'] ?? [];
          _addresses = list.map((item) => AddressModel.fromJson(item)).toList();
        }
      }
    } catch (e) {
      debugPrint('[AddressProvider] fetchAddresses error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addAddress({
    required String title,
    required String addressLine,
    required double latitude,
    required double longitude,
    bool isDefault = false,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.post('/api/addresses', {
        'title': title,
        'addressLine': addressLine,
        'latitude': latitude,
        'longitude': longitude,
        'isDefault': isDefault,
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        await fetchAddresses();
        return true;
      }
    } catch (e) {
      debugPrint('[AddressProvider] addAddress error: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> setDefaultAddress(String addressId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.patch('/api/addresses/$addressId/default', {});
      if (response.statusCode == 200) {
        await fetchAddresses();
        return true;
      }
    } catch (e) {
      debugPrint('[AddressProvider] setDefaultAddress error: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> deleteAddress(String addressId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.delete('/api/addresses/$addressId');
      if (response.statusCode == 200) {
        await fetchAddresses();
        return true;
      }
    } catch (e) {
      debugPrint('[AddressProvider] deleteAddress error: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }
}
