import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/shoe_model.dart';
import '../services/database_helper.dart';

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

    // 1. Try loading from local SQLite database cache first (instant rendering)
    try {
      final cachedWishlist = await DatabaseHelper.instance.getWishlist();
      if (cachedWishlist.isNotEmpty) {
        _favorites = cachedWishlist;
        _isLoading = false;
        notifyListeners(); // Alert UI immediately
      }
    } catch (e) {
      debugPrint('[fetchWishlist] SQLite cache read error: $e');
    }

    // 2. Fetch fresh list from remote backend REST API
    try {
      final response = await _apiService.get('/api/wishlist');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final List list = body['data'] ?? [];
          _favorites = list
              .where((item) => (item['product'] ?? item['Product']) != null)
              .map((item) {
                final productData = item['product'] ?? item['Product'];
                final shoe = ShoeModel.fromJson(productData);
                shoe.isFavourite = true;
                return shoe;
              })
              .toList();

          // 3. Cache the fresh remote wishlist to SQLite database
          await DatabaseHelper.instance.saveWishlist(_favorites);
        }
      } else {
        debugPrint('[fetchWishlist] Failed: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      debugPrint('[fetchWishlist] API call error: $e');
      // If API fails (e.g., offline), we keep the SQLite cache loaded above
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
          
          // Delete from local SQLite
          await DatabaseHelper.instance.removeWishlistItem(shoe.id);
          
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
          
          // Insert into local SQLite
          await DatabaseHelper.instance.insertWishlistItem(shoe);
          
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      debugPrint('[toggleFavorite] Error: $e');
    }
    return false;
  }

  // Clear local cache (e.g. on logout)
  Future<void> clearLocalCache() async {
    _favorites = [];
    await DatabaseHelper.instance.clearWishlist();
    notifyListeners();
  }
}

