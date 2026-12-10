import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/core/services/appwrite_service.dart';
import 'package:grocery_admin/data/models/review_model.dart';

/// Reviews moderation — admin sirf dekh + delete kar sakta hai
/// (likh/edit nahi — reviews customer app se aate hain).
/// `reviews` collection console mein abhi na bani ho to list
/// khaali milti hai aur saaf notice dikhta hai — crash nahi.
class ReviewsController extends GetxController {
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
    ever(searchQuery, (_) => _applyFilter());
    ever(activeProduct, (_) => _applyFilter());
    ever(activeRating, (_) => _applyFilter());
  }

  Future<void> loadReviews() async {
    isLoading.value = true;
    try {
      // Product naam ke liye pehle products lao (guest call —
      // fail ho jaye to bhi reviews dikhenge, naam "Unknown").
      try {
        final products = await AppwriteService.fetchAllProducts();
        productNames.value = {
          for (final p in products) p.id: p.name,
        };
      } catch (_) {}

      final reviews = await AppwriteService.fetchAllReviews();
      allReviews.value = reviews;
      _applyFilter();
    } catch (e) {
      Get.snackbar('Error', 'Failed to load reviews: $e',
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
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
