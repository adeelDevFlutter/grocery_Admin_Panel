import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/core/services/admin_cache.dart';
import 'package:grocery_admin/core/services/appwrite_service.dart';
import 'package:grocery_admin/data/models/order_model.dart';
import 'package:grocery_admin/modules/products/products_controller.dart';
import 'package:grocery_admin/core/services/order_voice_alert.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OrdersController extends GetxController {
  /// Orders list ka in-memory cache (TTL 3 minute) — dekho
  /// `admin_cache.dart`. Har navigation/refresh par poori list dobara
  /// download hoti thi; ab wapas aane par cached data foran dikhta hai.
  final _cache = AdminCache<OrderModel>(ttl: const Duration(minutes: 3));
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

  /// Naye order par bolti awaz on/off (default ON,
  /// setting browser mein save rehti hai).
  final RxBool voiceAlertEnabled = true.obs;
  Timer? _voicePollTimer;
  String? _latestKnownOrderId;
  bool _voiceBaselineSet = false;

  /// Aakhri load error — session na ho/expire ho to saaf
  /// wajah yahan rehti hai; guest list kabhi admin list
  /// ban kar nahi dikhti.
  final RxString errorMessage = ''.obs;

  /// Login/logout par badal jati hai. Purani session ki
  /// chalti hui fetch mukammal ho bhi jaye to us ka
  /// result nayi session ki list mein nahi lagta.
  int _sessionGeneration = 0;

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
    // Session restore main() mein controllers se pehle ho
    // chuka hota hai. Session ho to fresh orders lao;
    // na ho to guest fetch bilkul nahi — login ke baad
    // AuthController cache saaf kar ke force-reload karega.
    if (AppwriteService.hasAdminSession) {
      loadOrders();
    }
    ever(activeStatus, (_) => _applyFilter());
    // Search: har keystroke par poori list dobara filter karna lag
    // karta tha — 300ms debounce: user rukne par aik dafa filter.
    debounce(searchQuery, (_) => _applyFilter(),
        time: const Duration(milliseconds: 300));
    ever(slotFilter, (_) => _applyFilter());
    ever(sortBySlot, (_) => _applyFilter());
    _initVoiceAlert();
  }

  Future<void> _initVoiceAlert() async {
    final prefs = await SharedPreferences.getInstance();
    voiceAlertEnabled.value =
        prefs.getBool('order_voice_alert') ?? true;
    _voicePollTimer?.cancel();
    // Halki polling: har 30 second sirf sab se naye
    // order ki ID (1 document) — poori list nahi.
    _voicePollTimer =
        Timer.periodic(const Duration(seconds: 30), (_) {
      _checkNewOrder();
    });
    _checkNewOrder();
  }

  Future<void> setVoiceAlert(bool enabled) async {
    voiceAlertEnabled.value = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('order_voice_alert', enabled);
    if (enabled) unlockOrderVoice();
  }

  Future<void> _checkNewOrder() async {
    if (!AppwriteService.hasAdminSession) return;
    try {
      final latest = await AppwriteService.fetchLatestOrderId();
      if (!_voiceBaselineSet) {
        // Panel khulne par pehle se mojood orders par
        // awaz NAHI — sirf baseline yaad rakho.
        _voiceBaselineSet = true;
        _latestKnownOrderId = latest;
        return;
      }
      if (latest != null && latest != _latestKnownOrderId) {
        _latestKnownOrderId = latest;
        if (voiceAlertEnabled.value) speakOrderAlert();
        // Naya order list mein bhi foran dikhao.
        loadOrders(forceRefresh: true);
      }
    } catch (_) {
      // Polling fail ho to khamoshi — agli dafa phir try.
    }
  }

  @override
  void onClose() {
    _voicePollTimer?.cancel();
    super.onClose();
  }

  /// View khulne par cache check — fresh ho to kuch nahi (navigation
  /// foran, bina network); khaali/stale ho to [loadOrders] load ya
  /// background refresh karta hai. View ke `build` se call hota hai.
  void ensureLoaded() {
    if (!AppwriteService.hasAdminSession) {
      if (_cache.hasData ||
          allOrders.isNotEmpty ||
          filteredOrders.isNotEmpty ||
          isLoading.value) {
        clearSessionData();
      }
      return;
    }
    loadOrders();
  }

  /// Logout / session expiry / nayi login se pehle orders
  /// list + cache bilkul saaf karo. Chalti hui purani
  /// fetch ka result bhi ab list mein nahi lage ga.
  void clearSessionData() {
    _sessionGeneration++;
    _voiceBaselineSet = false;
    _latestKnownOrderId = null;
    _cache.invalidate();
    allOrders.clear();
    filteredOrders.clear();
    isLoading.value = false;
    errorMessage.value = '';
  }

  /// Orders load karo — cache ke saath (stale-while-revalidate):
  /// fresh cache → foran wapas, koi network/spinner nahi; stale
  /// cache → purani list foran dikhao, background mein taza karo;
  /// khaali cache → network se lao (spinner ke saath).
  /// [forceRefresh] (Refresh button) hamesha network se taza karta hai.
  Future<void> loadOrders({bool forceRefresh = false}) async {
    if (!AppwriteService.hasAdminSession) {
      clearSessionData();
      errorMessage.value =
          'Admin session nahi hai — dobara login karein, phir orders dikhenge.';
      // Refresh button explicitly dabaye to service ka saaf
      // error snackbar mein bhi dikhao; aam ensureLoaded par
      // guest fetch/snackbar spam nahi.
      if (forceRefresh) {
        await _fetchOrders(forceRefresh: true);
      }
      return;
    }
    if (_cache.isFresh && !forceRefresh) {
      if (allOrders.isEmpty && _cache.hasData) {
        allOrders.value = _cache.data!;
        _applyFilter();
      }
      return;
    }
    if (_cache.hasData && !forceRefresh) {
      // Stale — purani list dikhao, background mein taza karo.
      allOrders.value = _cache.data!;
      _applyFilter();
      unawaited(_fetchOrders(silent: true));
      return;
    }
    await _fetchOrders(forceRefresh: forceRefresh);
  }

  Future<void> _fetchOrders({
    bool silent = false,
    bool forceRefresh = false,
  }) async {
    final generation = _sessionGeneration;
    if (!silent) isLoading.value = true;
    try {
      final orders = await _cache.getOrFetch(
        fetch: AppwriteService.fetchAllOrders,
        forceRefresh: forceRefresh,
      );
      // Fetch ke darmiyan logout/login ho gaya ho to purani
      // session ka result list mein mat lagao.
      if (generation != _sessionGeneration ||
          !AppwriteService.hasAdminSession) {
        return;
      }
      allOrders.value   = orders;
      errorMessage.value = '';
      _applyFilter();
    } catch (e) {
      if (generation != _sessionGeneration) return;
      // Admin session na ho / expire ho gaya ho to purani
      // list bhi saaf karo aur saaf wajah batao — guest ya
      // stale list dekh kar "orders nahi aate" samajhna
      // ghalat hai; dobara login se theek hota hai.
      final hasSession = AppwriteService.hasAdminSession;
      if (!hasSession) {
        _cache.invalidate();
        allOrders.clear();
        filteredOrders.clear();
      }
      final message = hasSession
          ? 'Failed to load orders: $e'
          : 'Admin session nahi hai — dobara login karein, phir orders dikhenge. ($e)';
      errorMessage.value = message;
      Get.snackbar('Error', message,
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (!silent && generation == _sessionGeneration) {
        isLoading.value = false;
      }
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
  final generation = _sessionGeneration;
  if (!AppwriteService.hasAdminSession) {
    errorMessage.value =
        'Admin session nahi hai — dobara login karein, phir order status badlega.';
    Get.snackbar('Error', errorMessage.value,
        backgroundColor: const Color(0xFFE53935),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM);
    return false;
  }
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

    // Customer notification — sirf raaste mein / cancel par.
    // Peeche chalti hai, status change nahi rukta.
    if (newStatus == OrderStatus.onTheWay ||
        newStatus == OrderStatus.cancelled) {
      AppwriteService.sendOrderNotification(
        orderId: orderId,
        type: newStatus.name,
      );
    }

    // Update ke darmiyan logout/login ho gaya ho to purani
    // session ki local list/cache ko haath na lagao.
    if (generation != _sessionGeneration ||
        !AppwriteService.hasAdminSession) {
      return true;
    }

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
      // Status change kamyab — local list hi cache hai: waqt naya
      // kar do taaki agla load dobara download na kare.
      _cache.markFresh(allOrders);
      _applyFilter();
    }

    // Products list mein stock ki local sync — pehle yahan poora
    // `loadProducts()` (dobara ~20 requests) chalta tha; ab sirf
    // jin items ka stock badla un ka farq lagao, koi download nahi.
    _syncProductsStockLocally(order.items,
        wasActive: wasActive, nowCancelled: nowCancelled,
        wasCancelled: wasCancelled, nowActive: nowActive);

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

// Order status change ke baad products list mein stock ki LOCAL
// sync — server par stock `_adjustStock` se pehle hi badal chuka
// hota hai, is liye yahan poora `loadProducts()` (dobara ~20
// requests) chalane ki zaroorat nahi. Sirf jin items ka stock badla
// un ka farq cached products list mein lagao; products list khaali
// ho to kuch nahi — agla fetch taza stock laayega.
void _syncProductsStockLocally(
  List<OrderItemModel> items, {
  required bool wasActive,
  required bool nowCancelled,
  required bool wasCancelled,
  required bool nowActive,
}) {
  int delta = 0;
  if (wasActive && nowCancelled) {
    delta = 1; // cancelled → stock wapas
  } else if (wasCancelled && nowActive) {
    delta = -1; // dobara active → stock phir kato
  } else {
    return; // active → active: stock mein koi farq nahi
  }
  try {
    if (!Get.isRegistered<ProductsController>()) return;
    final productsCtrl = Get.find<ProductsController>();
    for (final item in items) {
      productsCtrl.updateStockLocally(
        productId: item.productId,
        delta: delta * item.quantity,
      );
    }
  } catch (_) {}
}
}
