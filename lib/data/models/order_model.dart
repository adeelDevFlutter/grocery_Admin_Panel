import 'dart:convert';

enum OrderStatus { pending, confirmed, preparing, onTheWay, delivered, cancelled }

/// Status string ko enum se milao — spaces/underscores/case se
/// farq nahi parta ('on the way' / 'on_the_way' / 'onTheWay'
/// sab `onTheWay` hain). Na milne par pending.
OrderStatus parseOrderStatus(String? raw) {
  final key = (raw ?? '').toLowerCase().replaceAll(RegExp(r'[\s_]'), '');
  return OrderStatus.values.firstWhere(
    (e) => e.name.toLowerCase() == key,
    orElse: () => OrderStatus.pending,
  );
}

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

/// One entry of an order's status timeline.
///
/// Appwrite mein ye `statusHistory` (String) attribute mein JSON
/// array ke tor par save hota hai:
/// `[{"status":"placed","at":"2026-12-11T10:00:00.000Z"}, ...]`
/// Attribute ya field na ho to history khaali hoti hai — app
/// kabhi crash nahi karta, timeline tab `placed` (order date)
/// + current status se banti hai.
class OrderStatusEvent {
  final String status;
  final DateTime at;

  const OrderStatusEvent({required this.status, required this.at});

  factory OrderStatusEvent.fromMap(Map<String, dynamic> m) =>
      OrderStatusEvent(
        status: m['status']?.toString() ?? '',
        at: DateTime.tryParse(m['at']?.toString() ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
    'status': status,
    'at': at.toIso8601String(),
  };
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

  /// Delivery slot — jaise customer app se aaya:
  /// khaali ya "ASAP" = jald az jald; ISO8601 date-time =
  /// us din/us waqt deliver karna hai; koi aur text =
  /// waisa hi dikhaya jata hai. Attribute na ho to ''.
  final String deliverySlot;

  /// Status timeline (parsed from `statusHistory` JSON string).
  /// Attribute na ho ya parse na ho to khaali list.
  final List<OrderStatusEvent> statusHistory;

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
    this.deliverySlot = '',
    this.statusHistory = const [],
  });

  int get totalItems => items.fold(0, (sum, i) => sum + i.quantity);

  // ── DELIVERY SLOT ─────────────────────────────────────
  /// Slot khaali ho ya "ASAP" likha ho → jald az jald.
  bool get isAsap {
    final s = deliverySlot.trim().toLowerCase();
    return s.isEmpty || s == 'asap';
  }

  /// Slot ISO8601 date-time ho to parsed DateTime, warna null
  /// (ASAP / khaali / plain text label).
  DateTime? get slotDateTime {
    if (isAsap) return null;
    return DateTime.tryParse(deliverySlot.trim());
  }

  /// Slot filter ke liye: 'asap' | 'today' | 'tomorrow' | 'dated' | 'none'.
  String get slotBucket {
    if (isAsap) return 'asap';
    final d = slotDateTime;
    if (d == null) return 'dated';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return 'today';
    if (diff == 1) return 'tomorrow';
    return 'dated';
  }

  /// Admin list/detail mein dikhane wala slot text.
  String get slotLabel => isAsap ? 'ASAP' : deliverySlot.trim();

  // ── STATUS HISTORY ────────────────────────────────────
  /// Is order ki history + naya status — aik status change
  /// par aik entry. Agar akhri entry pehle se wahi status ho
  /// to duplicate NAHI banta (null return hota hai — caller
  /// phir history bheje baghair status update kare).
  /// History khaali ho to pehle "placed" (order date) seed
  /// hoti hai, taaki timeline poori dikhe.
  String? nextStatusHistoryJson(OrderStatus newStatus, {DateTime? now}) {
    final at = now ?? DateTime.now();
    final entries = List<OrderStatusEvent>.from(statusHistory);
    if (entries.isNotEmpty && entries.last.status == newStatus.name) {
      return null;
    }
    if (entries.isEmpty) {
      entries.add(OrderStatusEvent(status: 'placed', at: createdAt));
      if (newStatus.name == 'placed') {
        return jsonEncode(entries.map((e) => e.toMap()).toList());
      }
    }
    entries.add(OrderStatusEvent(status: newStatus.name, at: at));
    return jsonEncode(entries.map((e) => e.toMap()).toList());
  }

  /// Detail dialog ki timeline ke liye events: history ho to
  /// wahi, warna placed (order date) + current status.
  List<OrderStatusEvent> get timelineEvents {
    if (statusHistory.isNotEmpty) return statusHistory;
    return [
      OrderStatusEvent(status: 'placed', at: createdAt),
      if (status.name != 'pending')
        OrderStatusEvent(status: status.name, at: createdAt),
    ];
  }

  static List<OrderStatusEvent> _parseHistory(dynamic raw) {
    if (raw == null) return const [];
    try {
      final decoded = raw is String ? jsonDecode(raw) : raw;
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(OrderStatusEvent.fromMap)
          .where((e) => e.status.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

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
      status: parseOrderStatus(m['status']?.toString()),
      address:   m['address'] ?? '',
       note: m['note']?.toString() ?? '',   // ← must exist
      createdAt: DateTime.tryParse(m['\$createdAt'] ?? '') ?? DateTime.now(),
      items:     items,
      deliverySlot: m['deliverySlot']?.toString() ?? '',
      statusHistory: _parseHistory(m['statusHistory']),
    );
  }
}
