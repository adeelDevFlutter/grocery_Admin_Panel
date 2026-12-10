import 'package:get/get.dart';
import 'package:grocery_admin/core/constants/app_constants.dart';
import 'package:grocery_admin/core/services/appwrite_service.dart';

class AuthController extends GetxController {
  final RxBool isLoggedIn = false.obs;
  final RxString error    = ''.obs;
  final RxBool  loading   = false.obs;

  Future<bool> login(String email, String password) async {
    loading.value = true;
    error.value   = '';

    await Future.delayed(const Duration(milliseconds: 400));

    if (email.trim() == AppConstants.adminEmail &&
        password == AppConstants.adminPassword) {
      // ── APPWRITE ADMIN SESSION ─────────────────────
      // Panel login ke saath Appwrite mein bhi admin ke tor
      // par sign in karo — is ke baghair orders nazar nahi
      // aate (naye orders sirf `user:` permission par hain),
      // status bhi nahi badalta aur reviews bhi nahi milte.
      // Console mein is email ka Appwrite user bana hua hona
      // chahiye (wahi email/password). Session na bane to login
      // rok do aur saaf wajah batao — khaali orders list se
      // behtar hai.
      try {
        await AppwriteService.createAdminSession(
          email: email.trim(),
          password: password,
        );
      } catch (e) {
        error.value =
            'Appwrite admin session nahi bana: $e '
            'Console mein is email ka Appwrite user banayein '
            '(Auth → Users → Create User, wahi email/password), '
            'aur orders collection mein us admin user ko '
            'Read + Update dein (reviews mein Read + Delete).';
        loading.value = false;
        return false;
      }

      isLoggedIn.value = true;
      loading.value    = false;
      return true;
    }

    error.value   = 'Invalid email or password';
    loading.value = false;
    return false;
  }

  Future<void> logout() async {
    // Pehle local login khatam (UI foran login par jaye), phir
    // Appwrite admin session khatam karo, taaki is browser
    // par baad mein koi aur orders/reviews na dekh sake.
    isLoggedIn.value = false;
    await AppwriteService.deleteAdminSession();
  }
}
