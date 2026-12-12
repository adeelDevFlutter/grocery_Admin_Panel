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

    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      error.value   = 'Invalid email or password';
      loading.value = false;
      return false;
    }

    // ── APPWRITE ADMIN SESSION ─────────────────────
    // Password code mein NAHI hai — Appwrite server khud
    // email/password verify karta hai (public repo aur
    // public hosting link ki wajah se code mein password
    // rakhna khatarnak tha: koi bhi parh kar panel mein
    // ghus sakta tha). Session ke baghair orders nazar
    // nahi aate (orders sirf `user:` permission par hain),
    // status bhi nahi badalta aur reviews bhi nahi milte.
    // Console mein admin ka Appwrite user bana hua hona
    // chahiye. Session na bane to login rok do aur saaf
    // wajah batao — khaali orders list se behtar hai.
    try {
      final userId = await AppwriteService.createAdminSession(
        email: trimmedEmail,
        password: password,
      );

      // Session ban gaya lekin ye admin nahi, koi customer
      // hai — panel mein ghusne na do, session khatam karo.
      if (userId != AppConstants.adminUserId) {
        await AppwriteService.deleteAdminSession();
        error.value   = 'Ye admin account nahi hai';
        loading.value = false;
        return false;
      }
    } catch (e) {
      error.value =
          'Login nahi hua: $e '
          'Email/password check karein. Console mein admin ka '
          'Appwrite user bana hona chahiye (Auth → Users), '
          'aur orders collection mein us admin user ko '
          'Read + Update dein (reviews mein Read + Delete).';
      loading.value = false;
      return false;
    }

    isLoggedIn.value = true;
    loading.value    = false;
    return true;
  }

  Future<void> logout() async {
    // Pehle local login khatam (UI foran login par jaye), phir
    // Appwrite admin session khatam karo, taaki is browser
    // par baad mein koi aur orders/reviews na dekh sake.
    isLoggedIn.value = false;
    await AppwriteService.deleteAdminSession();
  }
}
