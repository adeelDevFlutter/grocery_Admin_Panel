// lib/core/services/fcm_service.dart
// Admin panel only — sends FCM v1 push notifications via service account OAuth2
//
// RESTOCK SENDER — per-product topic:
// Ye sender restock alert sirf us product ke topic 'restock_<productId>'
// par bhejta hai. App side (groceryApp, `muse` branch) user sirf apne
// favourite products ke topics subscribe karta hai, is liye global topic
// 'restock_alerts' par bhejna BAND hai — warna alert sab users ko jata.
// NOTE: Is file mein service-account key pehle se maujood hai (public repo
// mein hardcoded hai). Is key ko Firebase console mein ROTATE karke
// --dart-define / env se dena chahiye — steps PR body mein hain. Naya code
// koi key add nahi karta.
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:pointycastle/export.dart';
import 'package:asn1lib/asn1lib.dart';

class FcmService {
  // ── SERVICE ACCOUNT ───────────────────────────────────
  static const _clientEmail =
      'firebase-adminsdk-fbsvc@grocery-app-26cc7.iam.gserviceaccount.com';

  static const _privateKeyPem = '-----BEGIN PRIVATE KEY-----\n'
      'MIIEvAIBADANBgkqhkiG9w0BAQEFAASCBKYwggSiAgEAAoIBAQCpH1HgqoB9b3sI\n'
      'l9vugXufx48m/JRFs82F2/MacyAPbQtXOzdR9+vtXSo2Lp2AG7CyhOBg4/tlmyYH\n'
      'nkzgXHBp07g693/3J/XedfFxQToHSfMkJYHAh17fSIEhqXwc2ipzBFAtiMr3c8jl\n'
      'f5fWCcTDa3BrPHtEFGYNP7RI+EDYqbfb+vdrrFwdQey66TtuDQCETbYHupnd3o5J\n'
      'RCMVPkORZKqInen6li6gbkFK3ePWw3v9/6aGw9g/LaKJFX0Cdm+HGk5F1Jg4IvsR\n'
      'TuMaIKsfiHxUEINQr1h4YNrIMFnySVj7J2uFFcVDiRXT8uwz9fdHPfCZtXIjA2x7\n'
      'PuG3sV/PAgMBAAECggEAJ3FPArMxIVABJTlpiR/4qYR8re6FVBZBjgEEmvwTk5Vu\n'
      'ais81SiZhPPP9u/7Opf6pz/XJrG0/XboMSmpqz/T1dKTamkzlnxi2r2uEChStMV5\n'
      '58m5j6Hirfd2alfhQsdc1BNC8cOv9nMx/Ng7nKcNlTf28YObCf8p59geH1CKqxzU\n'
      '0IzxiDIjc48YkDkt/EWcsTEf90/T7y9R/xlHehP0uvrocBvPq5O+uE2WamPMcAKn\n'
      'vDDL/HWDUTWyiKpEGYl0D38hoJtgMNh3vJBAJym4dX2i2KtPjiAEVSnZhPBCa6nn\n'
      'K4J5uo61+Y8bKdeqlCOjkubibfd6Pv5xwTV8/JX1fQKBgQDXN6RDarBJ6W7x95v/\n'
      'nVy+GtIpdjryBX+47zIlA80b4bPaQH9GpPnTEnSstGngYgZEqmyW7haMXYMKw8E2\n'
      'yo3YLvkUhU7V7+MOPHKTS0KVzhsuvRBMCGj594WMigPGJfz+R/Xh+dD2Qdlxc3em\n'
      'SvCpMeoV6y6Be0LxD5b6ALPeawKBgQDJK5L5F1MwQ3mr/tLUGQ0IXybL6gMdR9KG\n'
      'J9O6D60WDPjNWbGONz8LRHml34AVg76iu2JaFVCJLdlTq/Uz2z5tm0pAC7EiQjWD\n'
      'pbQ6T+uucTTjBxL4l4eoTgU5rbwI6qrJtJTL095JmKkBeh5kkpEwZSD7Yvt52uq4\n'
      'CnuGgJ2VLQKBgDEE1F4im7qJ96IXIqnq3qfSFhIpgq2DQR8PJB24Kuxx0PQiAptF\n'
      'kj1YE8kOYpsf2IulQYxy+CHKXsGB6q0fH4Wg1UyuPFGQDOg+Ll6MIsNaKWjQ2Tho\n'
      'JfjhPsLO4KMuHdyQ6Vkp/EVKpEsp4JO4t+3hl46cfYAyYgHj6iBRLqa3AoGAJSHu\n'
      '6h2dFF6QGehagB3zouT1Y1RZqND2Eh9N3J1CJLzWPAlfVdHqyCimj7CWkuITkTQn\n'
      'blta10doQyKNiznf5xlv9ixyUNGJ0TgH8W+JIFTzHyjSHqLRvoZQPppMCBVQ2xSD\n'
      'FrCP6mPMZmJlM8k+FYHFOcHGi3KWOsxsiqI49C0CgYA4yBqy600Tw1yaPUWE8YME\n'
      'YlsOno4ZpfIUX12ZVa2NkmTgOYqY/aMNiX/xswL/yY3WhFN0vLxP6T7IYEMPnkBE\n'
      'hZBU0p/fiZt4nBzDiCCiGO4ciDNCSgaEJSN5sW7U5OZGg30ThNibBJtQs5Y20H4g\n'
      'zfjQWT93uXiKQmrOChDB3Q==\n'
      '-----END PRIVATE KEY-----';

  static const _projectId  = 'grocery-app-26cc7';
  static const _scope      = 'https://www.googleapis.com/auth/firebase.messaging';
  static const _tokenUrl   = 'https://oauth2.googleapis.com/token';
  static const _fcmUrl     =
      'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send';

  // ── TOKEN CACHE ───────────────────────────────────────
  static String?   _token;
  static DateTime? _tokenExpiry;

  // ── GET ACCESS TOKEN ──────────────────────────────────
  static Future<String> _getToken() async {
    if (_token != null &&
        _tokenExpiry != null &&
        DateTime.now()
            .isBefore(_tokenExpiry!.subtract(const Duration(minutes: 5)))) {
      return _token!;
    }

    final now    = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final exp    = now + 3600;

    final headerB64 = _b64(jsonEncode({'alg': 'RS256', 'typ': 'JWT'}));
    final payloadB64 = _b64(jsonEncode({
      'iss':   _clientEmail,
      'scope': _scope,
      'aud':   _tokenUrl,
      'iat':   now,
      'exp':   exp,
    }));

    final sigInput  = '$headerB64.$payloadB64';
    final signature = _signRsa(sigInput);
    final jwt       = '$sigInput.$signature';

    final res = await http.post(
      Uri.parse(_tokenUrl),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'grant_type': 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        'assertion':  jwt,
      },
    );

    if (res.statusCode != 200) {
      throw Exception('Token error ${res.statusCode}: ${res.body}');
    }

    final data   = jsonDecode(res.body) as Map<String, dynamic>;
    _token       = data['access_token'] as String;
    _tokenExpiry = DateTime.now()
        .add(Duration(seconds: (data['expires_in'] as num).toInt()));

    print('✅ FCM token obtained');
    return _token!;
  }

  // ── RSA-SHA256 SIGN ───────────────────────────────────
  static String _signRsa(String input) {
    // Strip PEM headers and decode
    final pem = _privateKeyPem
        .replaceAll('-----BEGIN PRIVATE KEY-----', '')
        .replaceAll('-----END PRIVATE KEY-----', '')
        .replaceAll('\n', '')
        .trim();

    final keyDer = base64.decode(pem);

    // Parse PKCS#8 DER → extract RSA private key
    final asn1   = ASN1Parser(Uint8List.fromList(keyDer));
    final seq    = asn1.nextObject() as ASN1Sequence;
    final inner  = ASN1Parser(
        (seq.elements![2] as ASN1OctetString).octets!);
    final rsaSeq = inner.nextObject() as ASN1Sequence;

    BigInt readInt(int idx) =>
        (rsaSeq.elements[idx] as ASN1Integer).valueAsBigInteger;

    final privateKey = RSAPrivateKey(
      readInt(1), // modulus
      readInt(3), // private exponent
      readInt(4), // p
      readInt(5), // q
    );

    // Sign with RSASSA-PKCS1-v1_5 SHA-256
    final signer = RSASigner(SHA256Digest(), '0609608648016503040201');
    signer.init(true, PrivateKeyParameter<RSAPrivateKey>(privateKey));

    final inputBytes = Uint8List.fromList(utf8.encode(input));
    final sig        = signer.generateSignature(inputBytes) as RSASignature;

    return _b64Bytes(sig.bytes);
  }

  // ── SEND TO TOPIC ─────────────────────────────────────
  static Future<void> sendToTopic({
    required String topic,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    final token = await _getToken();

    final payload = jsonEncode({
      'message': {
        'topic':        topic,
        'notification': {'title': title, 'body': body},
        'android': {
          'priority': 'high',
          'notification': {
            'channel_id': 'restock_channel',
            'color':      '#4CAF50',
            'sound':      'default',
          },
        },
        'apns': {
          'payload': {
            'aps': {'sound': 'default', 'badge': 1},
          },
        },
        if (data != null) 'data': data,
      },
    });

    final res = await http.post(
      Uri.parse(_fcmUrl),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type':  'application/json',
      },
      body: payload,
    );

    print('📬 FCM ${res.statusCode}: ${res.body}');
    if (res.statusCode != 200) {
      throw Exception('FCM failed: ${res.body}');
    }
  }

  // ── RESTOCK SHORTCUT ──────────────────────────────────
  // Sirf us product ke topic par bhejta hai jiska stock wapas aaya hai.
  // Global 'restock_alerts' topic par bhejna BAND hai — app side user
  // sirf apne favourite products ke topics subscribe karta hai.
  static Future<void> sendRestockNotification({
    required String productId,
    required String productName,
    required int    newStock,
  }) =>
      sendToTopic(
        topic: 'restock_$productId',
        title: '🛒 Back in Stock!',
        body:
            '$productName is back in stock ($newStock available). Order now!',
        data: {
          'type':        'restock',
          'productId':   productId,
          'productName': productName,
          'stock':       newStock.toString(),
        },
      );

  // ── HELPERS ───────────────────────────────────────────
  static String _b64(String input) =>
      base64Url.encode(utf8.encode(input)).replaceAll('=', '');

  static String _b64Bytes(Uint8List bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');
}