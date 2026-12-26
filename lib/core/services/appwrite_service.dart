import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:grocery_admin/core/services/session_store.dart';
import 'package:http/http.dart' as http;
import 'package:grocery_admin/core/constants/app_constants.dart';
import 'package:grocery_admin/data/models/product_model.dart';
import 'package:grocery_admin/data/models/order_model.dart';
import 'package:grocery_admin/data/models/banner_model.dart';
import 'package:grocery_admin/data/models/review_model.dart';

class AppwriteService {
  static Map<String, String> get _headers => {
    'X-Appwrite-Project': AppConstants.projectId,
    'Content-Type': 'application/json',
  };

  // ── ADMIN SESSION ───────────────────────────────────────
  //
  // MASLA (Dec 2026): customer app ke orders ab sirf
  // `read/write user:<Appwrite ID>` par bante hain (security fix
  // — pehle `read("any")` tha, jis se koi bhi shakhs kisi ka bhi
  // order dekh/badal sakta tha). Admin panel sirf
  // X-Appwrite-Project header bhejta tha (guest), is liye naye
  // orders usko kabhi nahi milte the aur status bhi nahi badal
  // sakta tha. Ye glitch nahi, security fix ka side-effect tha.
  //
  // HAL: admin panel login ke waqt Appwrite mein bhi ek dedicated
  // admin user ke tor par sign in karta hai (email session) aur
  // orders + reviews wali calls us session ke saath jati hain
  // (`X-Appwrite-Session` header). Console mein orders collection
  // ki table permissions mein us admin user ko Read + Update dena
  // hota hai, aur reviews collection mein Read + Delete; Users
  // role ko table Read NAHI dena; Any ko kuch NAHI. Is se customer
  // sirf apne orders dekhta hai, admin saare orders dekh + status
  // badal sakta hai aur reviews moderate kar sakta hai.
  // "any" wapas NAHI laya gaya.
  //
  // NOTE: session sirf ORDERS + REVIEWS wali calls par lagta hai.
  // Products wali calls pehle jaisi guest rehti hain, taaki
  // products ka kaam bilkul na badle.
  //
  // REMEMBER ME: login ke baad session secret browser ke
  // localStorage mein save ho jata hai (SessionStore), is
  // liye refresh/revisit par dobara login nahi karna parta.
  // Password kabhi save nahi hota. App start par save
  // shuda session restore + verify hota hai (restoreAdminSession);
  // logout/expire par localStorage se bhi saaf ho jata hai.
  static String? _adminSession;

  /// Admin Appwrite session bana hua hai ya nahi.
  static bool get hasAdminSession =>
      _adminSession != null && _adminSession!.isNotEmpty;

  /// Maujooda session secret (login ke baad SessionStore
  /// mein save karne ke liye). Na ho to null.
  static String? get adminSessionSecret =>
      hasAdminSession ? _adminSession : null;

  static Map<String, String> get _adminHeaders => {
    ..._headers,
    if (hasAdminSession) 'X-Appwrite-Session': _adminSession!,
  };

  /// Orders/reviews ki har call se pehle admin session
  /// lazmi check karo. Session na ho to guest headers se
  /// chup-chaap purani `any`-permission wali list laana
  /// khatarnak confusion hai: panel asal admin list ke
  /// bajaye guest list dikha deta tha aur naye customer
  /// orders gayab lagte thay. Ab saaf error mile ga.
  static void _requireAdminSession(String action) {
    if (!hasAdminSession) {
      throw Exception(
        'Admin session nahi hai — dobara login karein. '
        '($action ke liye Appwrite admin session zaroori hai.)',
      );
    }
  }

  /// Admin email/password se Appwrite session banao.
  /// Console mein is email ka Appwrite user pehle se bana hua
  /// hona chahiye (wahi email/password jo panel login mein hai).
  /// Kamyabi par admin user ki ID return karta hai.
  /// Session na bane to Exception — caller login rok dega aur
  /// saaf wajah dikhayega.
  static Future<String> createAdminSession({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse(
      '${AppConstants.endpoint}/account/sessions/email',
    );
    // Appwrite 2.8.0 MASLA (Dec 2026, live verify kiya): POST
    // 201 deta hai lekin response body ka `secret` KHAALI
    // string hota hai — is liye sirf `body['secret']` par
    // bharosa karna login ko fail karta tha ('Appwrite ne
    // session secret nahi diya'). Asal secret
    // `X-Fallback-Cookies` response header mein hota hai:
    // `{"a_session_<projectId>":"<JWT>"}`. Header pane ke
    // liye request mein `X-Fallback-Cookies: true` bhejna
    // hota hai. Ye header CORS-exposed hai, is liye Flutter
    // web (browser) mein parha ja sakta hai — Set-Cookie
    // ke bar-aks. Dart http package mein header keys
    // lowercase hoti hain.
    final res = await http.post(
      uri,
      headers: {
        ..._headers,
        'X-Fallback-Cookies': 'true',
      },
      body: jsonEncode({'email': email, 'password': password}),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 201) {
      throw Exception(
        body['message'] ?? 'Appwrite session nahi bana (${res.statusCode})',
      );
    }
    // Pehle header se JWT lo; na mile to body ka secret try
    // karo (purane Appwrite versions ke liye); dono khaali hon
    // to pehle wala error. Secret milne ke baad isi se aage ki
    // calls authenticate hoti hain (browser cookie par bharosa
    // nahi — panel cross-origin hai).
    var secret = _secretFromFallbackCookies(res.headers);
    if (secret.isEmpty) {
      secret = body['secret']?.toString() ?? '';
    }
    if (secret.isEmpty) {
      throw Exception(
        'Appwrite ne session secret nahi diya — Appwrite version check karein',
      );
    }
    _adminSession = secret;

    // Session asal mein kaam karta hai ya nahi — foran verify
    // karo, taaki ghalat session ke saath orders khaali na dikhein.
    final meRes = await http.get(
      Uri.parse('${AppConstants.endpoint}/account'),
      headers: _adminHeaders,
    );
    if (meRes.statusCode != 200) {
      _adminSession = null;
      throw Exception(
        'Admin session verify nahi hua (${meRes.statusCode})',
      );
    }
    final meBody = jsonDecode(meRes.body) as Map<String, dynamic>;
    return meBody['\$id']?.toString() ?? '';
  }

  /// `X-Fallback-Cookies` response header se session JWT nikalo.
  /// Header ki JSON: `{"a_session_<projectId>":"<JWT>"}`.
  /// Header na ho / khaali ho / parse na ho to '' — caller
  /// phir body ka `secret` try karta hai.
  static String _secretFromFallbackCookies(
    Map<String, String> headers,
  ) {
    try {
      final raw = headers['x-fallback-cookies'];
      if (raw == null || raw.trim().isEmpty) return '';
      final parsed = jsonDecode(raw);
      if (parsed is! Map<String, dynamic>) return '';
      final key = 'a_session_${AppConstants.projectId}';
      return parsed[key]?.toString() ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Save shuda (localStorage wala) session restore karo
  /// aur Appwrite se verify karo — app start par chalta hai.
  ///
  /// Kamyabi par user ki ID return hoti hai (caller phir
  /// admin-ID gate check karta hai). Session expire/ghalat
  /// ho (401/403) to localStorage se bhi saaf kar ke null.
  /// Network masla ho (internet nahi / timeout) to session
  /// save rehne do aur null return karo — login screen
  /// dikhe gi, lekin agli refresh par dobara try hoga;
  /// sirf internet ki wajah se yaad rakha session zaya
  /// nahi hona chahiye.
  static Future<String?> restoreAdminSession(String secret) async {
    _adminSession = secret;
    try {
      final meRes = await http
          .get(
            Uri.parse('${AppConstants.endpoint}/account'),
            headers: _adminHeaders,
          )
          .timeout(const Duration(seconds: 8));
      if (meRes.statusCode == 200) {
        final meBody = jsonDecode(meRes.body) as Map<String, dynamic>;
        return meBody['\$id']?.toString() ?? '';
      }
      // Session asal mein khatam/ghalat hai — saaf karo.
      // Sirf wahi wala saaf ho jo verify ho raha tha; agar
      // darmiyan mein naya login save ho chuka ho to use
      // haath na lagao.
      _adminSession = null;
      await SessionStore.clearSessionIfMatches(secret);
      return null;
    } catch (_) {
      // Network/timeout — save shuda session rehne do.
      _adminSession = null;
      return null;
    }
  }

  /// Admin session khatam karo (logout). Best-effort — server
  /// fail ho bhi jaye to local session hamesha saaf hota hai,
  /// localStorage wala bhi (warna refresh par session
  /// wapas aa jata).
  static Future<void> deleteAdminSession() async {
    if (hasAdminSession) {
      try {
        await http.delete(
          Uri.parse('${AppConstants.endpoint}/account/sessions/current'),
          headers: _adminHeaders,
        );
      } catch (_) {}
    }
    _adminSession = null;
    await SessionStore.clearSession();
  }

  /// Local session foran saaf karo (401 aane par) —
  /// localStorage wala bhi, taaki expire session refresh
  /// par dobara restore na ho.
  ///
  /// EHMIYAT: safai sirf USI session ki hoti hai jo is
  /// waqt memory mein hai. Agar koi purani chalti hui call
  /// 401 de aur usi darmiyan user login kar ke naya
  /// session save kar chuka ho, to bina shart safai naya
  /// save shuda session bhi ura deti — phir refresh par
  /// dobara login maangta, halanke login ke waqt sab save
  /// ho chuka tha. Memory mein session hi na ho to
  /// localStorage ko haath hi nahi lagta.
  static void clearAdminSession() {
    final secret = _adminSession;
    _adminSession = null;
    if (secret != null && secret.isNotEmpty) {
      unawaited(SessionStore.clearSessionIfMatches(secret));
    }
  }

  static Uri _buildUri(String path, {List<Map<String, dynamic>>? queries}) {
    final base = Uri.parse('${AppConstants.endpoint}$path');
    if (queries == null || queries.isEmpty) return base;
    return base.replace(queryParameters: {
      'queries[]': queries.map((q) => jsonEncode(q)).toList(),
    });
  }


  // Add to appwrite_service.dart

static Future<void> updateProductStock(String productId, int newStock) async {
  final uri = _buildUri(
    '/databases/${AppConstants.databaseId}/collections/${AppConstants.productsCollection}/documents/$productId',
  );
  final res = await http.patch(
    uri,
    headers: _headers,
    body: jsonEncode({'data': {'stock': newStock}}),
  );
  if (res.statusCode != 200) {
    final body = jsonDecode(res.body);
    throw Exception(body['message']);
  }
}

static Future<ProductModel?> fetchProduct(String productId) async {
  final uri = _buildUri(
    '/databases/${AppConstants.databaseId}/collections/${AppConstants.productsCollection}/documents/$productId',
  );
  final res  = await http.get(uri, headers: _headers);
  final body = jsonDecode(res.body) as Map<String, dynamic>;
  if (res.statusCode != 200) return null;
  return ProductModel.fromMap(body, body['\$id']);
}

  // ── PRODUCTS ──────────────────────────────────────────
  static Future<List<ProductModel>> fetchAllProducts() async {
    final all    = <ProductModel>[];
    int   offset = 0;

    while (true) {
      final uri = _buildUri(
        '/databases/${AppConstants.databaseId}/collections/${AppConstants.productsCollection}/documents',
        queries: [
          {'method': 'limit',  'values': [100]},
          {'method': 'offset', 'values': [offset]},
        ],
      );
      final res  = await http.get(uri, headers: _headers);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200) throw Exception(body['message']);

      final docs = (body['documents'] as List)
          .map((d) => ProductModel.fromMap(d, d['\$id']))
          .toList();
      all.addAll(docs);
      if (docs.length < 100) break;
      offset += docs.length;
    }
    return all;
  }

  static Future<ProductModel> createProduct(ProductModel p) async {
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.productsCollection}/documents',
    );
    final res = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode({
        'documentId': 'unique()',
        'data': p.toMap(),
        'permissions': ['read("any")'],
      }),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 201) throw Exception(body['message']);
    return ProductModel.fromMap(body, body['\$id']);
  }

  static Future<ProductModel> updateProduct(String id, ProductModel p) async {
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.productsCollection}/documents/$id',
    );
    final res = await http.patch(
      uri,
      headers: _headers,
      body: jsonEncode({'data': p.toMap()}),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) throw Exception(body['message']);
    return ProductModel.fromMap(body, body['\$id']);
  }

  static Future<void> deleteProduct(String id) async {
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.productsCollection}/documents/$id',
    );
    final res = await http.delete(uri, headers: _headers);
    if (res.statusCode != 204) {
      final body = jsonDecode(res.body);
      throw Exception(body['message']);
    }
  }

  // ── IMAGE UPLOAD ──────────────────────────────────────
  static Future<String> uploadImage(Uint8List bytes, String fileName) async {
    final uri = Uri.parse(
      '${AppConstants.endpoint}/storage/buckets/${AppConstants.bucketId}/files',
    );
    final request = http.MultipartRequest('POST', uri)
      ..headers['X-Appwrite-Project'] = AppConstants.projectId
      ..fields['fileId'] = 'unique()'
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));

    final streamed = await request.send();
    final res      = await http.Response.fromStream(streamed);
    final body     = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 201) throw Exception(body['message']);
    return body['\$id'] as String;
  }

  static Future<void> deleteImage(String fileId) async {
    final uri = Uri.parse(
      '${AppConstants.endpoint}/storage/buckets/${AppConstants.bucketId}/files/$fileId',
    );
    await http.delete(uri, headers: {
      'X-Appwrite-Project': AppConstants.projectId,
    });
  }

  // ── ORDERS ────────────────────────────────────────────
  // NOTE: orders wali calls ADMIN SESSION ke saath jati hain
  // (_adminHeaders) — guest header se naye `user:` orders
  // kabhi nahi milte. Session na ho (login nahi hua / expire)
  // to saaf error, khaali list nahi.
  static Future<List<OrderModel>> fetchAllOrders() async {
    _requireAdminSession('Orders dekhne');
    final all    = <OrderModel>[];
    int   offset = 0;

    while (true) {
      final uri = _buildUri(
        '/databases/${AppConstants.databaseId}/collections/${AppConstants.ordersCollection}/documents',
        queries: [
          {'method': 'limit',    'values': [100]},
          {'method': 'offset',   'values': [offset]},
          {'method': 'orderDesc','attribute': '\$createdAt'},
        ],
      );
      final res  = await http.get(uri, headers: _adminHeaders);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 401) {
        clearAdminSession();
        throw Exception(
          'Admin session expired — dobara login karein. '
          '(Orders dekhne ke liye Appwrite admin session zaroori hai.)',
        );
      }
      if (res.statusCode != 200) throw Exception(body['message']);

      final docs = (body['documents'] as List)
          .map((d) => OrderModel.fromMap(d, d['\$id']))
          .toList();
      all.addAll(docs);
      if (docs.length < 100) break;
      offset += docs.length;
    }
    return all;
  }

  /// Sab se naye order ki ID — voice alert ki halki
  /// polling ke liye. Sirf 1 document aata hai (limit 1),
  /// poori orders list nahi, is liye free-tier reads
  /// bohat kam lagte hain.
  static Future<String?> fetchLatestOrderId() async {
    _requireAdminSession('Orders dekhne');
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.ordersCollection}/documents',
      queries: [
        {'method': 'limit', 'values': [1]},
        {'method': 'orderDesc', 'attribute': '\$createdAt'},
        {'method': 'select', 'values': ['\$id']},
      ],
    );
    final res = await http.get(uri, headers: _adminHeaders);
    if (res.statusCode == 401) {
      clearAdminSession();
      throw Exception('Admin session expired — dobara login karein.');
    }
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw Exception(body['message']);
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final docs = body['documents'] as List;
    if (docs.isEmpty) return null;
    return (docs.first as Map<String, dynamic>)['\$id'] as String?;
  }

  /// Order status badlo — aur agar `statusHistoryJson` diya gaya
  /// ho to use bhi saath likho (customer app ki tracking timeline
  /// isi se chalti hai). `statusHistory` attribute console mein
  /// abhi na bana ho to Appwrite pehli koshish reject karega —
  /// tab status update phir bhi hota hai (history likhna skip,
  /// update fail NAHI hota).
  static Future<void> updateOrderStatus(
    String id,
    String status, {
    String? statusHistoryJson,
  }) async {
    _requireAdminSession('Order status badalne');
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.ordersCollection}/documents/$id',
    );
    final data = <String, dynamic>{'status': status};
    if (statusHistoryJson != null) {
      data['statusHistory'] = statusHistoryJson;
    }
    final res = await http.patch(
      uri,
      headers: _adminHeaders,
      body: jsonEncode({'data': data}),
    );
    if (res.statusCode == 401) {
      clearAdminSession();
      throw Exception(
        'Admin session expired — dobara login karein. '
        '(Order status badalne ke liye Appwrite admin session zaroori hai.)',
      );
    }
    if (res.statusCode == 200) return;
    // statusHistory attribute abhi na bana ho → sirf status
    // dobara bhejo (history ke baghair). Koi aur error ho to
    // asal error hi upar jaye.
    if (statusHistoryJson != null) {
      final body = jsonDecode(res.body);
      final msg = (body['message']?.toString() ?? '').toLowerCase();
      if (msg.contains('statushistory') || msg.contains('attribute')) {
        final retry = await http.patch(
          uri,
          headers: _adminHeaders,
          body: jsonEncode({'data': {'status': status}}),
        );
        if (retry.statusCode == 200) return;
        final retryBody = jsonDecode(retry.body);
        throw Exception(retryBody['message']);
      }
      throw Exception(body['message']);
    }
    final body = jsonDecode(res.body);
    throw Exception(body['message']);
  }

  // ── REVIEWS (moderation) ──────────────────────────────
  // Reviews ADMIN SESSION se parhe/delete hote hain.
  // Collection console mein abhi na bani ho (404) to khaali
  // list milti hai — panel chalta rehta hai, crash nahi hota.
  static Future<List<ReviewModel>> fetchAllReviews() async {
    _requireAdminSession('Reviews dekhne');
    final all    = <ReviewModel>[];
    int   offset = 0;

    while (true) {
      final uri = _buildUri(
        '/databases/${AppConstants.databaseId}/collections/${AppConstants.reviewsCollection}/documents',
        queries: [
          {'method': 'limit',    'values': [100]},
          {'method': 'offset',   'values': [offset]},
          {'method': 'orderDesc','attribute': '\$createdAt'},
        ],
      );
      final res = await http.get(uri, headers: _adminHeaders);
      if (res.statusCode == 404) return <ReviewModel>[];
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 401) {
        clearAdminSession();
        throw Exception(
          'Admin session expired — dobara login karein. '
          '(Reviews dekhne ke liye Appwrite admin session zaroori hai.)',
        );
      }
      if (res.statusCode != 200) throw Exception(body['message']);

      final docs = (body['documents'] as List)
          .map((d) => ReviewModel.fromMap(d, d['\$id']))
          .toList();
      all.addAll(docs);
      if (docs.length < 100) break;
      offset += docs.length;
    }
    return all;
  }

  /// Review delete karo (moderation — sirf admin). Document
  /// pehle se na ho (404) to bhi kamyabi mano — maqsad yehi
  /// tha ke review list mein na rahe.
  static Future<void> deleteReview(String id) async {
    _requireAdminSession('Review delete karne');
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.reviewsCollection}/documents/$id',
    );
    final res = await http.delete(uri, headers: _adminHeaders);
    if (res.statusCode == 204 || res.statusCode == 404) return;
    if (res.statusCode == 401) {
      clearAdminSession();
      throw Exception(
        'Admin session expired — dobara login karein. '
        '(Review delete karne ke liye Appwrite admin session zaroori hai.)',
      );
    }
    final body = jsonDecode(res.body);
    throw Exception(body['message']);
  }


  // ── BANNERS (publicity, Dec 2026) ─────────────────────
  // Banner likhna/badlana/delete sirf ADMIN SESSION se
  // hota hai. Console mein banners collection par:
  // Read = Any (customer app guest parhta hai),
  // Create/Update/Delete = sirf admin user.
  // Collection/attributes tayyar na hon to list khaali
  // milti hai aur save par saaf error aata hai — panel
  // crash nahi hota.
  static Future<List<BannerModel>> fetchAllBanners() async {
    _requireAdminSession('Banners dekhne');
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.bannersCollection}/documents',
      queries: [
        {'method': 'limit', 'values': [100]},
      ],
    );
    final res = await http.get(uri, headers: _adminHeaders);
    if (res.statusCode == 404) return <BannerModel>[];
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 401) {
      clearAdminSession();
      throw Exception(
        'Admin session expired — dobara login karein. '
        '(Banners dekhne ke liye Appwrite admin session zaroori hai.)',
      );
    }
    if (res.statusCode != 200) throw Exception(body['message']);
    final banners = (body['documents'] as List)
        .map((d) => BannerModel.fromMap(d, d['\$id']))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return banners;
  }

  static Future<BannerModel> createBanner(BannerModel b) async {
    _requireAdminSession('Banner lagane');
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.bannersCollection}/documents',
    );
    final res = await http.post(
      uri,
      headers: _adminHeaders,
      body: jsonEncode({
        'documentId': 'unique()',
        'data': b.toMap(),
        // Customer app guest parhta hai — document par
        // read("any") lazmi hai, warna banner app mein
        // nazar nahi aaye ga.
        'permissions': ['read("any")'],
      }),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 401) {
      clearAdminSession();
      throw Exception(
        'Admin session expired — dobara login karein. '
        '(Banner lagane ke liye Appwrite admin session zaroori hai.)',
      );
    }
    if (res.statusCode != 201) throw Exception(body['message']);
    return BannerModel.fromMap(body, body['\$id']);
  }

  static Future<BannerModel> updateBanner(
      String id, BannerModel b) async {
    _requireAdminSession('Banner badalne');
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.bannersCollection}/documents/$id',
    );
    final res = await http.patch(
      uri,
      headers: _adminHeaders,
      body: jsonEncode({'data': b.toMap()}),
    );
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 401) {
      clearAdminSession();
      throw Exception(
        'Admin session expired — dobara login karein. '
        '(Banner badalne ke liye Appwrite admin session zaroori hai.)',
      );
    }
    if (res.statusCode != 200) throw Exception(body['message']);
    return BannerModel.fromMap(body, body['\$id']);
  }

  static Future<void> deleteBanner(String id) async {
    _requireAdminSession('Banner hatane');
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.bannersCollection}/documents/$id',
    );
    final res = await http.delete(uri, headers: _adminHeaders);
    if (res.statusCode == 204 || res.statusCode == 404) return;
    if (res.statusCode == 401) {
      clearAdminSession();
      throw Exception(
        'Admin session expired — dobara login karein. '
        '(Banner hatane ke liye Appwrite admin session zaroori hai.)',
      );
    }
    final body = jsonDecode(res.body);
    throw Exception(body['message']);
  }

  // ── NOTIFICATIONS via Appwrite Function ──────────────
  // FCM chabi panel code se nikaal di gayi hai — ab sirf
  // Function (send-order-notification) ke secret mein hai.
  // Restock alert bhi usi Function se jata hai.
  static Future<void> _callNotificationFunction(
    Map<String, dynamic> payload,
  ) async {
    const functionId = AppConstants.orderNotificationFunctionId;
    if (functionId.isEmpty || !hasAdminSession) return;
    try {
      await http.post(
        _buildUri('/functions/$functionId/executions'),
        headers: _adminHeaders,
        body: jsonEncode({'body': jsonEncode(payload)}),
      );
    } catch (_) {
      // Notification fail ho to panel ka kaam na ruke.
    }
  }

  /// Status onTheWay/cancelled honay par customer ko
  /// notification — Function order ki asal haalat check
  /// karke hi bhejti hai.
  static Future<void> sendOrderNotification({
    required String orderId,
    required String type,
  }) =>
      _callNotificationFunction({'type': type, 'orderId': orderId});

  static Future<void> sendRestockNotification({
    required String productId,
    required String productName,
    required int newStock,
  }) =>
      _callNotificationFunction({
        'type': 'restock',
        'productId': productId,
        'productName': productName,
      });

  // Add this method to AppwriteService in the admin panel:
// static Future<void> sendRestockNotification({
//   required String productName,
//   required int newStock,
// }) async {
//   // FCM HTTP v1 API — send to topic
//   // You need your Firebase Server Key from Firebase Console
//   // Project Settings → Cloud Messaging → Server Key
//   const serverKey = 'YOUR_FIREBASE_SERVER_KEY'; // ← replace this

//   final uri = Uri.parse(
//       'https://fcm.googleapis.com/fcm/send');

//   final res = await http.post(
//     uri,
//     headers: {
//       'Content-Type': 'application/json',
//       'Authorization': 'key=$serverKey',
//     },
//     body: jsonEncode({
//       'to': '/topics/restock_alerts',
//       'notification': {
//         'title': '🛒 Back in Stock!',
//         'body':
//             '$productName is back in stock ($newStock available). Order now!',
//         'sound': 'default',
//       },
//       'data': {
//         'type':        'restock',
//         'productName': productName,
//         'stock':       newStock.toString(),
//       },
//       'android': {
//         'notification': {
//           'channel_id': 'restock_channel',
//           'priority':   'high',
//           'color':      '#4CAF50',
//         },
//       },
//     }),
//   );

//   if (res.statusCode == 200) {
//     print('✅ Restock notification sent for $productName');
//   } else {
//     print('❌ FCM error: ${res.body}');
//     throw Exception('Failed to send notification');
//   }
// }
}
