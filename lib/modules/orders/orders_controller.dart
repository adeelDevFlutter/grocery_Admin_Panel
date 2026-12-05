import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/core/services/appwrite_service.dart';
import 'package:grocery_admin/data/models/order_model.dart';
import 'package:grocery_admin/modules/products/products_controller.dart';

class OrdersController extends GetxController {
  final RxList<OrderModel> allOrders      = <OrderModel>[].obs;
  final RxList<OrderModel> filteredOrders = <OrderModel>[].obs;
  final RxString activeStatus = 'all'.obs;
  final RxBool   isLoading    = false.obs;

  // orders_controller.dart — these getters should all be present:
int get totalOrders    => allOrders.length;
int get pendingCount   => allOrders.where((o) => o.status == OrderStatus.pending).length;
int get deliveredCount => allOrders.where((o) => o.status == OrderStatus.delivered).length;
double get totalRevenue => allOrders
    .where((o) => o.status != OrderStatus.cancelled)
    .fold(0.0, (sum, o) => sum + o.totalAmount);

  @override
  void onInit() {
    super.onInit();
    loadOrders();
    ever(activeStatus, (_) => _applyFilter());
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
    if (activeStatus.value == 'all') {
      filteredOrders.value = allOrders.toList();
    } else {
      filteredOrders.value = allOrders
          .where((o) => o.status.name == activeStatus.value)
          .toList();
    }
  }

//   Future<bool> updateStatus(String orderId, OrderStatus status) async {
//     try {
//       await AppwriteService.updateOrderStatus(orderId, status.name);
//       final idx = allOrders.indexWhere((o) => o.id == orderId);
//       if (idx != -1) {
//         final o = allOrders[idx];
//         allOrders[idx] = OrderModel(
//           id: o.id, userId: o.userId, userEmail: o.userEmail,
//           phone: o.phone, items: o.items, totalAmount: o.totalAmount,
//           status: status, address: o.address, createdAt: o.createdAt,
//         );
//         _applyFilter();
//       }
//       return true;
//     } catch (e) {
//       Get.snackbar('Error', e.toString(),
//           backgroundColor: const Color(0xFFE53935),
//           colorText: Colors.white,
//           snackPosition: SnackPosition.BOTTOM);
//       return false;
//     }
//   }

//   // Stats
//   int get totalOrders   => allOrders.length;
//   int get pendingCount  => allOrders.where((o) => o.status == OrderStatus.pending).length;
//   int get deliveredCount => allOrders.where((o) => o.status == OrderStatus.delivered).length;
//   double get totalRevenue => allOrders
//       .where((o) => o.status != OrderStatus.cancelled)
//       .fold(0.0, (sum, o) => sum + o.totalAmount);
// }

// orders_controller.dart — replace updateStatus method entirely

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

    // Update status in Appwrite
    await AppwriteService.updateOrderStatus(orderId, newStatus.name);

    // Update local list
    final idx = allOrders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      final o = allOrders[idx];
      allOrders[idx] = OrderModel(
        id: o.id, userId: o.userId, userEmail: o.userEmail,
        phone: o.phone, items: o.items, totalAmount: o.totalAmount,
        status: newStatus, address: o.address, createdAt: o.createdAt,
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
