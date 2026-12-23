import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:grocery_admin/core/services/appwrite_service.dart';
import 'package:grocery_admin/data/models/banner_model.dart';

/// Publicity banners — admin yahan se picture lagata/
/// hatata hai, on/off karta hai, tartib badalta hai aur
/// tap action choose karta hai. Customer app home par
/// search ke neeche active banners tartib se dikhata hai;
/// koi active banner na ho to app mein banner hissa
/// gayab aur featured products auto-slide karte hain.
class BannersController extends GetxController {
  final RxList<BannerModel> banners = <BannerModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  int get activeCount => banners.where((b) => b.isActive).length;

  @override
  void onInit() {
    super.onInit();
    if (AppwriteService.hasAdminSession) {
      loadBanners();
    }
  }

  /// View khulne par — session na ho to purani list saaf.
  void ensureLoaded() {
    if (!AppwriteService.hasAdminSession) {
      banners.clear();
      errorMessage.value = '';
      return;
    }
    if (banners.isEmpty && !isLoading.value) loadBanners();
  }

  Future<void> loadBanners() async {
    if (!AppwriteService.hasAdminSession) {
      banners.clear();
      return;
    }
    isLoading.value = true;
    errorMessage.value = '';
    try {
      banners.assignAll(await AppwriteService.fetchAllBanners());
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  /// Naya banner ya edit save karo. [imageBytes] diye hon
  /// to pehle picture bucket mein upload hoti hai.
  /// Kamyabi par true.
  Future<bool> saveBanner({
    BannerModel? existing,
    required String title,
    required bool isActive,
    required String actionType,
    required String actionValue,
    Uint8List? imageBytes,
    String? imageFileName,
  }) async {
    try {
      var imageId = existing?.imageId ?? '';
      if (imageBytes != null) {
        imageId = await AppwriteService.uploadImage(
          imageBytes,
          imageFileName ?? 'banner.jpg',
        );
      }
      if (imageId.isEmpty) {
        throw Exception('Banner ki picture lazmi hai.');
      }
      final banner = BannerModel(
        id: existing?.id ?? '',
        imageId: imageId,
        title: title.trim(),
        isActive: isActive,
        // Naya banner aakhir mein lage — tartib baad mein
        // upar/neeche se badal sakte hain.
        sortOrder: existing?.sortOrder ??
            (banners.isEmpty
                ? 0
                : banners
                        .map((b) => b.sortOrder)
                        .reduce((a, b) => a > b ? a : b) +
                    1),
        actionType: actionType,
        actionValue: actionType == 'category' ? actionValue : '',
      );
      if (existing == null) {
        await AppwriteService.createBanner(banner);
      } else {
        await AppwriteService.updateBanner(existing.id, banner);
        // Picture badli ho to purani bucket se hata do —
        // free-tier storage fazool na bhare.
        if (imageBytes != null &&
            existing.imageId.isNotEmpty &&
            existing.imageId != imageId) {
          await AppwriteService.deleteImage(existing.imageId);
        }
      }
      await loadBanners();
      return true;
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      return false;
    }
  }

  Future<void> toggleActive(BannerModel banner, bool value) async {
    try {
      await AppwriteService.updateBanner(
        banner.id,
        banner.copyWith(isActive: value),
      );
      await loadBanners();
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    }
  }

  /// Tartib mein aik qadam upar (-1) ya neeche (+1) —
  /// padosi banner se sortOrder badal kar.
  Future<void> move(BannerModel banner, int direction) async {
    final index = banners.indexWhere((b) => b.id == banner.id);
    final target = index + direction;
    if (index < 0 || target < 0 || target >= banners.length) return;
    final other = banners[target];
    try {
      // sortOrder barabar hon (maslan sab 0) to badlaav
      // kaam nahi karega — pehle poori list ko 0,1,2...
      // tartib do, phir padosi se badlo.
      final needsNormalize = banners
              .map((b) => b.sortOrder)
              .toSet()
              .length !=
          banners.length;
      if (needsNormalize) {
        for (var i = 0; i < banners.length; i++) {
          if (banners[i].sortOrder != i) {
            await AppwriteService.updateBanner(
              banners[i].id,
              banners[i].copyWith(sortOrder: i),
            );
          }
        }
      }
      await AppwriteService.updateBanner(
        banner.id,
        banner.copyWith(sortOrder: target),
      );
      await AppwriteService.updateBanner(
        other.id,
        other.copyWith(sortOrder: index),
      );
      await loadBanners();
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> deleteBanner(BannerModel banner) async {
    try {
      await AppwriteService.deleteBanner(banner.id);
      if (banner.imageId.isNotEmpty) {
        await AppwriteService.deleteImage(banner.imageId);
      }
      await loadBanners();
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    }
  }
}
