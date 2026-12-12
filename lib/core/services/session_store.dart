import 'package:shared_preferences/shared_preferences.dart';

/// ── REMEMBER ME (persistent session) ──────────────────────
///
/// Aik dafa login ke baad session browser ke localStorage
/// mein save rehta hai (shared_preferences web par
/// localStorage hi use karta hai), is liye page refresh ya
/// tab band kar ke dobara kholne par dobara email/password
/// nahi likhna parta — logout ya session expire (Appwrite
/// default 30 din) tak panel khula milta hai.
///
/// PASSWORD KABHI SAVE NAHI HOTA. Browser storage mein para
/// password koi bhi (browser tak rasai wala) nikaal sakta
/// hai. Gmail/Facebook bhi password nahi, session yaad
/// rakhte hain — yehi professional tareeqa hai.
///
/// Sirf do cheezein save hoti hain:
///  • session secret/JWT (login ke baad Appwrite deta hai)
///  • email (login screen par prefill ke liye; secret nahi)
class SessionStore {
  static const String _sessionKey = 'admin_session_secret';
  static const String _emailKey = 'admin_email';

  /// Login kamyab (admin-ID gate pass) ke baad session +
  /// email save karo.
  static Future<void> saveSession({
    required String sessionSecret,
    required String email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, sessionSecret);
    await prefs.setString(_emailKey, email);
  }

  /// Save shuda session secret, na ho to null.
  static Future<String?> readSession() async {
    final prefs = await SharedPreferences.getInstance();
    final secret = prefs.getString(_sessionKey);
    if (secret == null || secret.isEmpty) return null;
    return secret;
  }

  /// Yaad rakha hua email (prefill ke liye), na ho to ''.
  static Future<String> readEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailKey) ?? '';
  }

  /// Sirf session saaf karo (logout / expire / ghalat
  /// account). Email rehne do taaki login screen par
  /// pehle se likha mile — password phir bhi likhna
  /// pare ga.
  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}
