import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/core/services/admin_cache.dart';
import 'package:grocery_admin/core/services/appwrite_service.dart';
import 'package:grocery_admin/data/models/review_model.dart';
import 'package:grocery_admin/modules/products/products_controller.dart';

/// Reviews moderation — admin sirf dekh + delete kar sakta hai
/// (likh/edit nahi — reviews customer app se aate hain).
/// `reviews` collection console mein abhi na bani ho to list
/// khaali milti hai aur saaf notice dikhta hai — crash nahi.
class ReviewsController extends GetxController {
  /// Reviews list ka in-memory cache (TTL 3 minute) — dekho
  /// `admin_cache.dart`. Reviews kholna pehle poora products
  /// catalogue (~20 requests, sirf product naam ke liye) + reviews
  /// dobara download karta tha; ab dono cached hain.
  final _cache = AdminCache<ReviewModel>(ttl: const Duration(minutes: 3));
  final RxList<ReviewModel> allReviews      = <ReviewModel>[].obs;
  final RxList<ReviewModel> filteredReviews = <ReviewModel>[].obs;

  /// productId → product naam (products list se).
  final RxMap<String, String> productNames = <String, String>{}.obs;

  /// Search: product naam / user naam / comment.
  final RxString searchQuery = ''.obs;

  /// Product filter: 'all' ya productId.
  final RxString activeProduct = 'all'.obs;

  /// Rating filter: 0 = sab, warna 1–5.
  final RxInt activeRating = 0.obs;

  final RxBool isLoading = false.obs;

  int get totalReviews => allReviews.length;

  double get averageRating {
    if (allReviews.isEmpty) return 0;
    final sum = allReviews.fold<int>(0, (s, r) => s + r.rating);
    return sum / allReviews.length;
  }

  /// Products jin par reviews hain — filter dropdown ke liye.
  List<String> get reviewedProductIds {
    final ids = allReviews.map((r) => r.productId).toSet().toList();
    ids.sort((a, b) =>
        productName(a).toLowerCase().compareTo(productName(b).toLowerCase()));
    return ids;
  }

  String productName(String productId) =>
      productNames[productId] ?? 'Unknown product';

  @override
  void onInit() {
    super.onInit();
    loadReviews();
    // Search: har keystroke par dobara filter lag karta tha —
    // 300ms debounce: user rukne par aik dafa filter.
    debounce(searchQuery, (_) => _applyFilter(),
        time: const Duration(milliseconds: 300));
    ever(activeProduct, (_) => _applyFilter());
    ever(activeRating, (_) => _applyFilter());
  }

  /// View khulne par cache check — fresh ho to kuch nahi (navigation
  /// foran, bina network); khaali/stale ho to [loadReviews] load ya
  /// background refresh karta hai. View ke `build` se call hota hai.
  void ensureLoaded() {
    loadReviews();
  }

  /// Reviews load karo — cache ke saath (stale-while-revalidate):
  /// fresh cache → foran wapas, koi network/spinner nahi; stale
  /// cache → purani list foran dikhao, background mein taza karo;
  /// khaali cache → network se lao (spinner ke saath).
  /// [forceRefresh] (Refresh button) hamesha network se taza karta hai.
  Future<void> loadReviews({bool forceRefresh = false}) async {
    if (_cache.isFresh && !forceRefresh) {
      if (allReviews.isEmpty && _cache.hasData) {
        allReviews.value = _cache.data!;
        _applyFilter();
      }
      return;
    }
    if (_cache.hasData && !forceRefresh) {
      // Stale — purani list dikhao, background mein taza karo.
      allReviews.value = _cache.data!;
      _applyFilter();
      unawaited(_fetchReviews(silent: true));
      return;
    }
    await _fetchReviews(forceRefresh: forceRefresh);
  }

  Future<void> _fetchReviews({
    bool silent = false,
    bool forceRefresh = false,
  }) async {
    if (!silent) isLoading.value = true;
    try {
      // Product naam ke liye pehle products lao — lekin seedha
      // `fetchAllProducts()` NAHI (poora catalogue dobara download
      // hota tha); ProductsController ka cached data istemal karo
      // (fresh ho to koi network nahi; khaali ho to wohi load karega).
      await _loadProductNames();

      final reviews = await _cache.getOrFetch(
        fetch: AppwriteService.fetchAllReviews,
        forceRefresh: forceRefresh,
      );
      allReviews.value = reviews;
      _applyFilter();
    } catch (e) {
      Get.snackbar('Error', 'Failed to load reviews: $e',
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (!silent) isLoading.value = false;
    }
  }

  Future<void> _loadProductNames() async {
    try {
      if (!Get.isRegistered<ProductsController>()) return;
      final productsCtrl = Get.find<ProductsController>();
      await productsCtrl.loadProducts();
      productNames.value = {
        for (final p in productsCtrl.allProducts) p.id: p.name,
      };
    } catch (_) {
      // Naam na milen to bhi reviews dikhenge ("Unknown product").
    }
  }

  void _applyFilter() {
    var list = allReviews.toList();
    if (activeProduct.value != 'all') {
      list = list.where((r) => r.productId == activeProduct.value).toList();
    }
    if (activeRating.value > 0) {
      list = list.where((r) => r.rating == activeRating.value).toList();
    }
    final q = searchQuery.value.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((r) {
        return productName(r.productId).toLowerCase().contains(q) ||
            r.userName.toLowerCase().contains(q) ||
            r.comment.toLowerCase().contains(q);
      }).toList();
    }
    filteredReviews.value = list;
  }

  /// Review delete karo (moderation). Kamyabi par list se
  /// foran hatao; fail ho to error dikhao, list waisi hi rahe.
  Future<bool> deleteReview(ReviewModel review) async {
    try {
      await AppwriteService.deleteReview(review.id);
      allReviews.removeWhere((r) => r.id == review.id);
      // Delete kamyab — local list hi cache hai, waqt naya kar do.
      _cache.markFresh(allReviews);
      // Is product ka akhri review gaya ho to product filter
      // wapas 'all' karo — warna dropdown mein aisi value reh
      // jati hai jo items mein nahi (Flutter error).
      if (activeProduct.value != 'all' &&
          !allReviews.any((r) => r.productId == activeProduct.value)) {
        activeProduct.value = 'all';
      }
      _applyFilter();
      return true;
    } catch (e) {
      Get.snackbar('Error', e.toString(),
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
      return false;
    }
  }
}
