import 'dart:convert';

enum OrderStatus { pending, confirmed, preparing, delivered, cancelled }

class OrderItemModel {
  final String productId;
  final String productName;
  final String imageId;
  final double price;
  final int quantity;

  OrderItemModel({
    required this.productId,
    required this.productName,
    required this.imageId,
    required this.price,
    required this.quantity,
  });

  double get subtotal => price * quantity;

  factory OrderItemModel.fromMap(Map<String, dynamic> m) => OrderItemModel(
    productId:   m['productId'] ?? '',
    productName: m['productName'] ?? '',
    imageId:     m['imageId'] ?? '',
    price:       (m['price'] as num?)?.toDouble() ?? 0.0,
    quantity:    (m['quantity'] as num?)?.toInt() ?? 1,
  );
}

class OrderModel {
  final String id;
  final String userId;
  final String userEmail;
  final String phone;
  final List<OrderItemModel> items;
  final double totalAmount;
  final OrderStatus status;
  final String address;
  final String note; 
  final DateTime createdAt;

  OrderModel({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.phone,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.address,
    this.note = '',
    required this.createdAt,
  });

  int get totalItems => items.fold(0, (sum, i) => sum + i.quantity);

  factory OrderModel.fromMap(Map<String, dynamic> m, String id) {
    List<OrderItemModel> items = [];
    try {
      final decoded = jsonDecode(m['items'].toString()) as List;
      items = decoded.map((i) => OrderItemModel.fromMap(i as Map<String, dynamic>)).toList();
    } catch (_) {}

    return OrderModel(
      id:          id,
      userId:      m['userId'] ?? '',
      userEmail:   m['userEmail'] ?? '',
      phone:       m['phone'] ?? '',
      totalAmount: (m['totalAmount'] as num?)?.toDouble() ?? 0.0,
      status: OrderStatus.values.firstWhere(
        (e) => e.name == (m['status'] ?? 'pending'),
        orElse: () => OrderStatus.pending,
      ),
      address:   m['address'] ?? '',
       note: m['note']?.toString() ?? '',   // ← must exist
      createdAt: DateTime.tryParse(m['\$createdAt'] ?? '') ?? DateTime.now(),
      items:     items,
    );
  }
}
