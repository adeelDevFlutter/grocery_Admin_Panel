import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:grocery_admin/core/services/appwrite_service.dart';
import 'package:grocery_admin/data/models/product_model.dart';

class ProductsController extends GetxController {
  final RxList<ProductModel> allProducts     = <ProductModel>[].obs;
  final RxList<ProductModel> filteredProducts = <ProductModel>[].obs;
  final RxString activeCategory = 'all'.obs;
  final RxString searchQuery    = ''.obs;
  final RxBool   isLoading      = false.obs;
  

  @override
  void onInit() {
    super.onInit();
    loadProducts();
    ever(activeCategory, (_) => _applyFilter());
    ever(searchQuery,    (_) => _applyFilter());
  }

  Future<void> loadProducts() async {
    isLoading.value = true;
    try {
      final products      = await AppwriteService.fetchAllProducts();
      allProducts.value   = products;
      _applyFilter();
    } catch (e) {
      Get.snackbar('Error', 'Failed to load products: $e',
          backgroundColor: const Color(0xFFE53935),
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }

  void _applyFilter() {
    var list = allProducts.toList();
    if (activeCategory.value != 'all') {
      list = list.where((p) => p.categoryId == activeCategory.value).toList();
    }
    if (searchQuery.value.isNotEmpty) {
      list = list.where((p) =>
          p.name.toLowerCase().contains(searchQuery.value.toLowerCase()))
          .toList();
    }
    filteredProducts.value = list;
  }

  Future<bool> saveProduct({
  required ProductModel product,
  required bool isNew,
  Uint8List? imageBytes,
  String? imageFileName,
  String? oldImageId,
  int? previousStock, // ← new param, doesn't break anything
}) async {
  try {
    String imageId = product.imageId;

    // Upload new image if provided
    if (imageBytes != null && imageFileName != null) {
      imageId = await AppwriteService.uploadImage(
          imageBytes, imageFileName);
      if (oldImageId != null && oldImageId.isNotEmpty) {
        try { await AppwriteService.deleteImage(oldImageId); } catch (_) {}
      }
    }

    final updated = ProductModel(
      id:          product.id,
      name:        product.name,
      name_ur:     product.name_ur,
      price:       product.price,
      imageId:     imageId,
      categoryId:  product.categoryId,
      description: product.description,
      description_ur: product.description_ur,
      unit:        product.unit,
      isAvailable: product.isAvailable,
      isFeatured:  product.isFeatured,
      stock:       product.stock,
      brand:       product.brand.trim(),
      brand_ur:    product.brand_ur.trim(),
      discountPercent: product.discountPercent,
    );

    if (isNew) {
      final created = await AppwriteService.createProduct(updated);
      allProducts.add(created);
    } else {
      await AppwriteService.updateProduct(product.id, updated);
      final idx = allProducts.indexWhere((p) => p.id == product.id);
      if (idx != -1) allProducts[idx] = updated;

      // ── Restock notification ───────────────────────
      // Only fires when stock goes from 0 → positive number
      if (previousStock != null &&
          previousStock <= 0 &&
          product.stock > 0) {
        try {
          await AppwriteService.sendRestockNotification(
            productName: product.name,
            newStock:    product.stock,
          );
          Get.snackbar(
            '🔔 Notification Sent',
            'Users notified that ${product.name} is back in stock',
            backgroundColor: const Color(0xFF4CAF50),
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 3),
          );
        } catch (_) {
          // Notification failed but save succeeded — not critical
        }
      }
    }

    _applyFilter();
    return true;
  } catch (e) {
    // The `discountPercent` attribute does not exist in Appwrite yet: the
    // server rejects the save as an unknown/invalid attribute. Say so
    // plainly instead of showing the raw Appwrite error.
    final msg = e.toString();
    final lower = msg.toLowerCase();
    final isMissingDiscountAttribute = lower.contains('discountpercent') ||
        (lower.contains('attribute') &&
            (lower.contains('invalid') ||
                lower.contains('unknown') ||
                lower.contains('not valid') ||
                lower.contains('not found')));
    Get.snackbar(
        'Error',
        isMissingDiscountAttribute
            ? 'Could not save: first create the "discountPercent" attribute (Integer, 0-100) in the Appwrite console → products collection, then try again.'
            : msg,
        backgroundColor: const Color(0xFFE53935),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM);
    return false;
  }
}

  Future<bool> deleteProduct(ProductModel product) async {
    try {
      await AppwriteService.deleteProduct(product.id);
      if (product.imageId.isNotEmpty) {
        try { await AppwriteService.deleteImage(product.imageId); } catch (_) {}
      }
      allProducts.removeWhere((p) => p.id == product.id);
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

  Map<String, int> get countByCategory {
    final map = <String, int>{};
    for (final p in allProducts) {
      map[p.categoryId] = (map[p.categoryId] ?? 0) + 1;
    }
    return map;
  }
}
