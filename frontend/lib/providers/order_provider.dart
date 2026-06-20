import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/order_model.dart';

class OrderProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<OrderModel> _orders = [];
  bool _isLoading = false;

  List<OrderModel> get orders => _orders;
  bool get isLoading => _isLoading;

  // ── Fetch Order History ────────────────────────────────────────────────────
  Future<void> fetchOrders() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/api/orders');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final List list = body['data'] ?? [];
          _orders = list.map((item) => OrderModel.fromJson(item)).toList();
        }
      }
    } catch (_) {}

    _isLoading = false;
    notifyListeners();
  }

  // ── Initiate ABA PayWay payment (returns purchase form fields) ─────────────
  Future<Map<String, dynamic>?> initiatePayment(String orderId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.post('/api/payments/initiate', {
        'orderId': int.tryParse(orderId) ?? 0,
      });

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          _isLoading = false;
          notifyListeners();
          return body['data'];
        }
      }
    } catch (_) {}

    _isLoading = false;
    notifyListeners();
    return null;
  }

  // ── Check ABA transaction status via check-transaction-2 ─────────────────
  /// Returns: `{ 'paid': bool, 'paymentStatus': String, 'order': {...} }`
  Future<Map<String, dynamic>?> checkTransaction(String tranId) async {
    try {
      final response = await _apiService.post('/api/payments/check-transaction', {
        'tran_id': tranId,
      });

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          return body['data'];
        }
      }
    } catch (_) {}

    return null;
  }

  // ── Simulate Webhook (sandbox testing) ───────────────────────────────────
  Future<bool> simulateWebhook(String transactionId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.post('/api/payments/simulate-webhook', {
        'tran_id': transactionId,
      });

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          await fetchOrders();
          _isLoading = false;
          notifyListeners();
          return true;
        }
      }
    } catch (_) {}

    _isLoading = false;
    notifyListeners();
    return false;
  }

  // ── Pay / Manually confirm an order ───────────────────────────────────────
  Future<bool> payOrder({
    required String orderId,
    required String paymentMethod,
    required String transactionId,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.post('/api/orders/$orderId/pay', {
        'paymentMethod': paymentMethod,
        'transactionId': transactionId,
        'apipaywayRef': transactionId,
        'rawResponse': {'status': 'SUCCESS', 'code': 200}
      });

      if (response.statusCode == 200) {
        await fetchOrders();
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (_) {}

    _isLoading = false;
    notifyListeners();
    return false;
  }
}
