import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/shoe_model.dart';

class WishlistProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<ShoeModel> _favorites = [];
  bool _isLoading = false;

  List<ShoeModel> get favorites => _favorites;
  bool get isLoading => _isLoading;

  bool isProductFavorite(String productId) {
    return _favorites.any((shoe) => shoe.id == productId);
  }

  // Fetch Wishlist Items
  Future<void> fetchWishlist() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/api/wishlist');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final List list = body['data'] ?? [];
          // Backend alias is 'product' (lowercase) — match exactly
          _favorites = list
              .where((item) => (item['product'] ?? item['Product']) != null)
              .map((item) {
                final productData = item['product'] ?? item['Product'];
                final shoe = ShoeModel.fromJson(productData);
                shoe.isFavourite = true;
                return shoe;
              })
              .toList();
        }
      } else {
        debugPrint('[fetchWishlist] Failed: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      debugPrint('[fetchWishlist] Error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  // Toggle Favorite Status
  Future<bool> toggleFavorite(ShoeModel shoe) async {
    final isFav = isProductFavorite(shoe.id);
    final urlPath = '/api/wishlist';

    try {
      if (isFav) {
        final response = await _apiService.delete('$urlPath/${shoe.id}');
        if (response.statusCode == 200) {
          _favorites.removeWhere((item) => item.id == shoe.id);
          shoe.isFavourite = false;
          notifyListeners();
          return true;
        }
      } else {
        final response = await _apiService.post(urlPath, {
          'productId': int.tryParse(shoe.id) ?? 0,
        });
        if (response.statusCode == 200 || response.statusCode == 201) {
          shoe.isFavourite = true;
          _favorites.add(shoe);
          notifyListeners();
          return true;
        }
      }
    } catch (_) {}
    return false;
  }
}
