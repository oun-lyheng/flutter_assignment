import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/shoe_model.dart';
import '../models/category_model.dart';

class ProductProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<CategoryModel> _categories = [];
  List<ShoeModel> _products = [];
  ShoeModel? _selectedProduct;
  bool _isLoading = false;

  int _selectedCategoryIndex = 0; // 0 means "All"
  String _searchQuery = '';
  double? _minPrice;
  double? _maxPrice;
  String? _sort;

  List<CategoryModel> get categories => _categories;
  List<ShoeModel> get products => _products;
  ShoeModel? get selectedProduct => _selectedProduct;
  bool get isLoading => _isLoading;

  int get selectedCategoryIndex => _selectedCategoryIndex;
  String get searchQuery => _searchQuery;
  double? get minPrice => _minPrice;
  double? get maxPrice => _maxPrice;
  String? get sort => _sort;

  void setCategoryIndex(int index, {bool fetch = true}) {
    _selectedCategoryIndex = index;
    notifyListeners();
    if (fetch) {
      fetchProducts();
    }
  }

  void setSearchQuery(String query, {bool fetch = true}) {
    _searchQuery = query;
    notifyListeners();
    if (fetch) {
      fetchProducts();
    }
  }

  void setFilters({double? min, double? max, String? sortVal, bool fetch = true}) {
    _minPrice = min;
    _maxPrice = max;
    _sort = sortVal;
    notifyListeners();
    if (fetch) {
      fetchProducts();
    }
  }

  void clearFilters({bool fetch = true}) {
    _minPrice = null;
    _maxPrice = null;
    _sort = null;
    notifyListeners();
    if (fetch) {
      fetchProducts();
    }
  }

  // Fetch Categories
  Future<void> fetchCategories() async {
    try {
      final response = await _apiService.get('/api/categories', requireAuth: false);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final List list = body['data'] ?? [];
          _categories = list.map((item) => CategoryModel.fromJson(item)).toList();
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  // Fetch Products matching search, categories, sorting & price range
  Future<void> fetchProducts() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Build queries
      final Map<String, String> queryParams = {};
      if (_searchQuery.isNotEmpty) {
        queryParams['search'] = _searchQuery;
      }
      
      // Category Id filter: categories has length.
      // Index 0 represents "All", Index > 0 represents Category id maps
      if (_selectedCategoryIndex > 0 && _categories.length >= _selectedCategoryIndex) {
        queryParams['categoryId'] = _categories[_selectedCategoryIndex - 1].id;
      }

      if (_minPrice != null) queryParams['minPrice'] = _minPrice!.toString();
      if (_maxPrice != null) queryParams['maxPrice'] = _maxPrice!.toString();
      if (_sort != null) queryParams['sort'] = _sort!;

      // Convert map to query string format
      final queryStr = Uri(queryParameters: queryParams).query;
      final path = '/api/products${queryStr.isNotEmpty ? "?$queryStr" : ""}';

      final response = await _apiService.get(path, requireAuth: false);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final List list = body['data'] is Map ? (body['data']['products'] ?? []) : (body['data'] ?? []);
          _products = list.map((item) => ShoeModel.fromJson(item)).toList();
        }
      }          
    } catch (_) {}

    _isLoading = false;
    notifyListeners();
  }

  // Fetch Eager-loaded Product gallery details by ID
  Future<ShoeModel?> fetchProductById(String id) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/api/products/$id', requireAuth: false);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          _selectedProduct = ShoeModel.fromJson(body['data']);
          _isLoading = false;
          notifyListeners();
          return _selectedProduct;
        }
      }
    } catch (_) {}

    _isLoading = false;
    notifyListeners();
    return null;
  }
}
