import 'dart:convert';
import 'dart:typed_data';
import 'package:grocery_admin/core/services/fcm_service.dart';
import 'package:http/http.dart' as http;
import 'package:grocery_admin/core/constants/app_constants.dart';
import 'package:grocery_admin/data/models/product_model.dart';
import 'package:grocery_admin/data/models/order_model.dart';

class AppwriteService {
  static Map<String, String> get _headers => {
    'X-Appwrite-Project': AppConstants.projectId,
    'Content-Type': 'application/json',
  };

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
  static Future<List<OrderModel>> fetchAllOrders() async {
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
      final res  = await http.get(uri, headers: _headers);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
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

  static Future<void> updateOrderStatus(String id, String status) async {
    final uri = _buildUri(
      '/databases/${AppConstants.databaseId}/collections/${AppConstants.ordersCollection}/documents/$id',
    );
    final res = await http.patch(
      uri,
      headers: _headers,
      body: jsonEncode({'data': {'status': status}}),
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body);
      throw Exception(body['message']);
    }
  }

  // In appwrite_service.dart — replace sendRestockNotification:
static Future<void> sendRestockNotification({
  required String productId,
  required String productName,
  required int newStock,
}) => FcmService.sendRestockNotification(
      productId:   productId,
      productName: productName,
      newStock:    newStock,
    );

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
