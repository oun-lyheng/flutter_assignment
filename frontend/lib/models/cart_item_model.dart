import 'shoe_model.dart';

class CartItemModel {
  final String id;
  final String productId;
  final int quantity;
  final String color;
  final String size;
  final ShoeModel? product;

  CartItemModel({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.color,
    required this.size,
    this.product,
  });

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    return CartItemModel(
      id: json['id']?.toString() ?? '',
      productId: json['productId']?.toString() ?? '',
      quantity: int.tryParse(json['quantity'].toString()) ?? 1,
      color: json['color'] ?? '',
      size: json['size']?.toString() ?? '',
      product: (json['product'] != null || json['Product'] != null)
          ? ShoeModel.fromJson(json['product'] ?? json['Product'])
          : null,
    );
  }
}
