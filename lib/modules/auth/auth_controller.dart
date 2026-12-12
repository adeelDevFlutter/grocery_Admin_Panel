import 'package:get/get.dart';
import 'package:grocery_admin/core/constants/app_constants.dart';
import 'package:grocery_admin/core/services/appwrite_service.dart';
import 'package:grocery_admin/core/services/session_store.dart';

class AuthController extends GetxController {
  final RxBool isLoggedIn = false.obs;
  final RxString error    = ''.obs;
  final RxBool  loading   = false.obs;

  /// Yaad rakha hua email — login screen par prefill ke
  /// liye (secret nahi hai). Password kabhi save nahi hota.
  String rememberedEmail = '';

  /// App start par save shuda session restore karo
  /// (remember me). Session valid ho aur admin ka hi ho
  /// to seedha dashboard; warna login screen (email
  /// prefilled). main() isay runApp se pehle await karta
  /// hai, taaki login screen ki jhalak na aaye aur baqi
  /// controllers (orders waghera) session ke saath hi
  /// load hon.
  Future<void> restoreSession() async {
    try {
      rememberedEmail = await SessionStore.readEmail();
      final secret = await SessionStore.readSession();
      if (secret == null) return;

      final userId = await AppwriteService.restoreAdminSession(secret);
      if (userId == null) return; // expire/network — login screen

      // Save shuda session admin ka nahi hai — khatam karo,
      // panel mein ghusne na do (login wala hi gate).
      if (userId != AppConstants.adminUserId) {
        await AppwriteService.deleteAdminSession();
        return;
      }

      isLoggedIn.value = true;
    } catch (_) {
      // Restore fail ho to bhi app login screen se khule —
      // crash kabhi nahi.
      isLoggedIn.value = false;
    }
  }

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

    // REMEMBER ME: gate pass ho gaya — email HAR haal mein
    // save karo (prefill ke liye), aur session secret mile
    // to wo bhi, taaki refresh/revisit par dobara login na
    // karna pare. Pehle dono aik saath bandhe the: secret
    // na mile to email bhi save nahi hota tha. Password
    // save NAHI hota (browser storage se nikaala ja sakta
    // hai). Save fail ho bhi jaye to login phir bhi kamyab
    // hai — sirf is dafa yaad nahi rahe ga.
    try {
      rememberedEmail = trimmedEmail;
      await SessionStore.saveEmail(trimmedEmail);
      final secret = AppwriteService.adminSessionSecret;
      if (secret != null) {
        await SessionStore.saveSession(
          sessionSecret: secret,
          email: trimmedEmail,
        );
      }
    } catch (_) {}

    isLoggedIn.value = true;
    loading.value    = false;
    return true;
  }

  Future<void> logout() async {
    // Pehle local login khatam (UI foran login par jaye), phir
    // Appwrite admin session khatam karo, taaki is browser
    // par baad mein koi aur orders/reviews na dekh sake.
    // deleteAdminSession localStorage wala save shuda
    // session bhi saaf karta hai — refresh par session
    // wapas nahi aaye ga. Email prefill ke liye rehta hai.
    isLoggedIn.value = false;
    await AppwriteService.deleteAdminSession();
  }
}
