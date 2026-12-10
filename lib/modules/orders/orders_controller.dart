import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/core/services/appwrite_service.dart';
import 'package:grocery_admin/data/models/order_model.dart';
import 'package:grocery_admin/modules/products/products_controller.dart';

class OrdersController extends GetxController {
  final RxList<OrderModel> allOrders      = <OrderModel>[].obs;
  final RxList<OrderModel> filteredOrders = <OrderModel>[].obs;
  final RxString activeStatus = 'all'.obs;

  /// Search: customer naam (email) / phone / order id / address.
  final RxString searchQuery = ''.obs;

  /// Slot filter: 'all' | 'asap' | 'today' | 'tomorrow' | 'dated'.
  final RxString slotFilter = 'all'.obs;

  /// true ho to list slot ke hisaab se sort hoti hai
  /// (ASAP pehle, phir sab se nazdeek slot, phir baghair slot);
  /// false ho to naye orders pehle (default).
  final RxBool sortBySlot = false.obs;

  final RxBool   isLoading    = false.obs;

  // orders_controller.dart — these getters should all be present:
int get totalOrders    => allOrders.length;
int get pendingCount   => allOrders.where((o) => o.status == OrderStatus.pending).length;
int get deliveredCount => allOrders.where((o) => o.status == OrderStatus.delivered).length;
double get totalRevenue => allOrders
    .where((o) => o.status != OrderStatus.cancelled)
    .fold(0.0, (sum, o) => sum + o.totalAmount);

  /// Aaj ke orders (dashboard card) — order ki tareekh aaj ho.
  int get todayOrdersCount {
    final now = DateTime.now();
    return allOrders.where((o) =>
        o.createdAt.year == now.year &&
        o.createdAt.month == now.month &&
        o.createdAt.day == now.day).length;
  }

  /// Aaj ki revenue (dashboard card) — aaj ke, cancelled nahi.
  double get todayRevenue {
    final now = DateTime.now();
    return allOrders
        .where((o) =>
            o.status != OrderStatus.cancelled &&
            o.createdAt.year == now.year &&
            o.createdAt.month == now.month &&
            o.createdAt.day == now.day)
        .fold(0.0, (sum, o) => sum + o.totalAmount);
  }

  @override
  void onInit() {
    super.onInit();
    loadOrders();
    ever(activeStatus, (_) => _applyFilter());
    ever(searchQuery, (_) => _applyFilter());
    ever(slotFilter, (_) => _applyFilter());
    ever(sortBySlot, (_) => _applyFilter());
  }

  Future<void> loadOrders() async {
    isLoading.value = true;
    try {
      final orders      = await AppwriteService.fetchAllOrders();
      allOrders.value   = orders;
      _applyFilter();
    } catch (e) {
      // Admin session na ho / expire ho gaya ho to user ko saaf
      // wajah batao — khaali list dekh kar "orders nahi aate"
      // samajhna ghalat hai; dobara login se theek hota hai.
      final message = AppwriteService.hasAdminSession
          ? 'Failed to load orders: $e'
          : 'Admin session nahi hai — dobara login karein, phir orders dikhenge. ($e)';
      Get.snackbar('Error', message,
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }

  void _applyFilter() {
    var list = allOrders.toList();

    // Status filter
    if (activeStatus.value != 'all') {
      list = list
          .where((o) => o.status.name == activeStatus.value)
          .toList();
    }

    // Slot filter
    if (slotFilter.value != 'all') {
      list = list
          .where((o) => o.slotBucket == slotFilter.value)
          .toList();
    }

    // Search: naam (email) / phone / order id / address
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((o) {
        return o.id.toLowerCase().contains(q) ||
            o.userEmail.toLowerCase().contains(q) ||
            o.phone.toLowerCase().contains(q) ||
            o.address.toLowerCase().contains(q);
      }).toList();
    }

    // Sort
    if (sortBySlot.value) {
      list.sort((a, b) => _slotSortKey(a).compareTo(_slotSortKey(b)));
    } else {
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    filteredOrders.value = list;
  }

  /// Slot sort key: ASAP (0) → aaj/kal ki dated slots (1, waqt
  /// ke hisaab se) → plain-text slot (2) → koi slot nahi (3).
  /// Key string compare se ASAP pehle, phir tareekh ascending.
  String _slotSortKey(OrderModel o) {
    if (o.isAsap) return '0';
    final d = o.slotDateTime;
    if (d != null) {
      return '1${d.toIso8601String()}';
    }
    if (o.deliverySlot.trim().isNotEmpty) return '2';
    return '3';
  }

Future<bool> updateStatus(String orderId, OrderStatus newStatus) async {
  try {
    final order = allOrders.firstWhere((o) => o.id == orderId);
    final oldStatus = order.status;

    // ── STOCK LOGIC ───────────────────────────────────
    // cancelled → any active status = deduct stock again
    // any status → cancelled        = restore stock
    final wasActive    = oldStatus != OrderStatus.cancelled;
    final nowCancelled = newStatus == OrderStatus.cancelled;
    final wasCancelled = oldStatus == OrderStatus.cancelled;
    final nowActive    = newStatus != OrderStatus.cancelled;

    if (wasActive && nowCancelled) {
      // Restore stock for each item
      await _adjustStock(order.items, restore: true);
    } else if (wasCancelled && nowActive) {
      // Deduct stock again
      await _adjustStock(order.items, restore: false);
    }

    // ── STATUS HISTORY ────────────────────────────────
    // Nayi entry purani history ke saath likho — aik change
    // par aik entry (duplicate ho to null → history skip).
    // `statusHistory` attribute na bana ho to service khud
    // history ke baghair retry karti hai — update fail nahi
    // hota. Local copy mein history tab hi badlo jab service
    // ne history bheji ho.
    final historyJson = order.nextStatusHistoryJson(newStatus);
    await AppwriteService.updateOrderStatus(
      orderId,
      newStatus.name,
      statusHistoryJson: historyJson,
    );

    // Update local list
    final idx = allOrders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      final o = allOrders[idx];
      allOrders[idx] = OrderModel(
        id: o.id, userId: o.userId, userEmail: o.userEmail,
        phone: o.phone, items: o.items, totalAmount: o.totalAmount,
        status: newStatus, address: o.address, createdAt: o.createdAt,
        note: o.note,
        deliverySlot: o.deliverySlot,
        statusHistory: historyJson == null
            ? o.statusHistory
            : [
                ...o.statusHistory,
                if (o.statusHistory.isEmpty)
                  OrderStatusEvent(status: 'placed', at: o.createdAt),
                OrderStatusEvent(status: newStatus.name, at: DateTime.now()),
              ],
      );
      _applyFilter();
    }

    // Also update products controller stock values
    _syncProductsStock();

    return true;
  } catch (e) {
    Get.snackbar('Error', e.toString(),
        backgroundColor: const Color(0xFFE53935),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM);
    return false;
  }
}

Future<void> _adjustStock(
    List<OrderItemModel> items, {required bool restore}) async {
  for (final item in items) {
    try {
      // Fetch current stock from Appwrite
      final product =
          await AppwriteService.fetchProduct(item.productId);
      if (product == null) continue;

      final currentStock = product.stock;
      final newStock = restore
          ? currentStock + item.quantity   // cancelled → restore
          : currentStock - item.quantity;  // active again → deduct

      // Never go below 0
      final safeStock = newStock < 0 ? 0 : newStock;

      await AppwriteService.updateProductStock(
          item.productId, safeStock);

      print('📦 Stock ${restore ? "restored" : "deducted"}: '
            '${item.productName} → $currentStock → $safeStock');
    } catch (e) {
      print('⚠️ Stock update failed for ${item.productId}: $e');
    }
  }
}

// Reload products so stock shows updated in products table
void _syncProductsStock() {
  try {
    Get.find<ProductsController>().loadProducts();
  } catch (_) {}
}
}
