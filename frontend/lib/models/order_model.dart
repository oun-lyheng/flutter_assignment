class OrderModel {
  final String id;
  final double totalAmount;
  final String status;
  final String createdAt;
  final List<OrderItemModel> items;
  final PaymentModel? payment;

  OrderModel({
    required this.id,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    required this.items,
    this.payment,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    var itemsList = <OrderItemModel>[];
    var rawItems = json['items'] ?? json['OrderItems'];
    if (rawItems != null && rawItems is List) {
      itemsList = (rawItems as List)
          .map((item) => OrderItemModel.fromJson(item))
          .toList();
    }

    return OrderModel(
      id: json['id']?.toString() ?? '',
      totalAmount: double.tryParse(json['total']?.toString() ?? json['totalAmount']?.toString() ?? '0.0') ?? 0.0,
      status: json['status'] ?? 'Pending',
      createdAt: json['createdAt'] ?? '',
      items: itemsList,
      payment: (json['payment'] != null || json['Payment'] != null)
          ? PaymentModel.fromJson(json['payment'] ?? json['Payment'])
          : null,
    );
  }
}

class OrderItemModel {
  final String id;
  final String name;
  final double unitPrice;
  final int quantity;
  final String color;
  final String size;
  final String imageUrl;

  OrderItemModel({
    required this.id,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    required this.color,
    required this.size,
    required this.imageUrl,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    String img = '';
    if (json['product'] != null && json['product']['imageUrl'] != null) {
      img = json['product']['imageUrl']?.toString() ?? '';
    }
    return OrderItemModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      unitPrice: double.tryParse(json['price']?.toString() ?? json['unitPrice']?.toString() ?? '0.0') ?? 0.0,
      quantity: int.tryParse(json['quantity']?.toString() ?? '1') ?? 1,
      color: json['color'] ?? '',
      size: json['size']?.toString() ?? '',
      imageUrl: img,
    );
  }
}

class PaymentModel {
  final String id;
  final String status;
  final String transactionId;
  final String paymentMethod;

  PaymentModel({
    required this.id,
    required this.status,
    required this.transactionId,
    required this.paymentMethod,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id']?.toString() ?? '',
      status: json['status'] ?? 'Pending',
      transactionId: json['transactionId'] ?? '',
      paymentMethod: json['paymentMethod'] ?? '',
    );
  }
}
