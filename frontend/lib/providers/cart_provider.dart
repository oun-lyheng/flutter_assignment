import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/cart_item_model.dart';

class CartProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<CartItemModel> _items = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<CartItemModel> get items => _items;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  double get totalAmount {
    return _items.fold(0.0, (sum, item) {
      final price = item.product?.price ?? 0.0;
      return sum + (price * item.quantity);
    });
  }

  // Fetch Cart Items
  Future<void> fetchCart() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/api/cart');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final List list = body['data'] ?? [];
          _items = list.map((item) => CartItemModel.fromJson(item)).toList();
        }
      }
    } catch (_) {}

    _isLoading = false;
    notifyListeners();
  }

  // Add Item to Cart
  Future<bool> addToCart({
    required String productId,
    required int quantity,
    required String color,
    required String size,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.post('/api/cart', {
        'productId': int.tryParse(productId) ?? 0,
        'quantity': quantity,
        'color': color,
        'size': size,
      });

      final body = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        // Refresh local list
        await fetchCart();
        return true;
      } else {
        _errorMessage = body['message'] ?? 'Failed to add item to cart';
      }
    } catch (e) {
      _errorMessage = 'Connection error: $e';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  // Update Cart Quantity
  Future<bool> updateQuantity(String cartItemId, int quantity) async {
    try {
      final response = await _apiService.patch('/api/cart/$cartItemId', {
        'quantity': quantity,
      });

      if (response.statusCode == 200) {
        // Direct local update to feel fast
        final index = _items.indexWhere((item) => item.id == cartItemId);
        if (index >= 0) {
          final oldItem = _items[index];
          _items[index] = CartItemModel(
            id: oldItem.id,
            productId: oldItem.productId,
            quantity: quantity,
            color: oldItem.color,
            size: oldItem.size,
            product: oldItem.product,
          );
          notifyListeners();
        }
        return true;
      }
    } catch (_) {}
    return false;
  }

  // Remove Item
  Future<bool> removeFromCart(String cartItemId) async {
    try {
      final response = await _apiService.delete('/api/cart/$cartItemId');
      if (response.statusCode == 200) {
        _items.removeWhere((item) => item.id == cartItemId);
        notifyListeners();
        return true;
      }
    } catch (_) {}
    return false;
  }

  // Checkout (Creates an Order on server, but cart is not cleared until paid)
  Future<Map<String, dynamic>?> checkout() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.post('/api/orders/checkout', {});
      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);
        _isLoading = false;
        notifyListeners();
        return body['data'];
      } else {
        // Log the actual error from the server
        debugPrint('[checkout] Failed with status ${response.statusCode}: ${response.body}');
        _errorMessage = jsonDecode(response.body)['message'] ?? 'Checkout failed';
      }
    } catch (e) {
      debugPrint('[checkout] Exception: $e');
      _errorMessage = 'Connection error: $e';
    }

    _isLoading = false;
    notifyListeners();
    return null;
  }
}
