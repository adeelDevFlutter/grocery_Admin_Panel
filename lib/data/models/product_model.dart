class ProductModel {
  final String id;
  final String name;
  final double price;
  final String imageId;
  final String categoryId;
  final String description;
  final String unit;
  final bool isAvailable;
  final bool isFeatured;
  final int stock;
  final String description_ur;
  final String name_ur;
  final String brand;
  final String brand_ur;
  /// Discount percentage (0–100). 0 = no discount. Sent to Appwrite as an
  /// integer in `discountPercent`. The attribute must exist in the products
  /// collection first (Appwrite console) — otherwise saving a product fails
  /// with a clear "create the attribute first" message (see saveProduct).
  final int discountPercent;

  ProductModel({
    required this.id,
    required this.name,
    required this.price,
    required this.imageId,
    required this.categoryId,
    required this.description,
    required this.description_ur,
    required this.name_ur,
    this.unit = '',
    this.isAvailable = true,
    this.isFeatured = false,
    this.stock = 0,
    this.brand = '',
    this.brand_ur = '',
    this.discountPercent = 0,
  });

  /// True when a discount is set (> 0). At 0 the feature is inert: nothing
  /// changes in list, price display or payload behaviour.
  bool get hasDiscount => discountPercent > 0;

  /// Price after discount, rounded to whole rupees. At 0% this is the
  /// plain price rounded to whole rupees.
  int get discountedPrice => hasDiscount
      ? (price * (100 - discountPercent) / 100).round()
      : price.round();

  /// Defensive parse: missing / wrong-type / out-of-range values become 0
  /// (or the clamped value), never a crash.
  static int _parseDiscountPercent(dynamic v) {
    int parsed;
    if (v is num) {
      parsed = v.toInt();
    } else if (v is String) {
      parsed = int.tryParse(v.trim()) ?? 0;
    } else {
      parsed = 0;
    }
    if (parsed < 0) return 0;
    if (parsed > 100) return 100;
    return parsed;
  }

  factory ProductModel.fromMap(Map<String, dynamic> m, String id) => ProductModel(
    id:          id,
    name:        m['name']?.toString() ?? '',
    description: m['description']?.toString() ?? '',
    price:       (m['price'] as num?)?.toDouble() ?? 0.0,
    imageId:     m['imageId']?.toString() ?? '',
    categoryId:  m['category']?.toString() ?? '',
    unit:        m['unit']?.toString() ?? '',
    isAvailable: m['isAvailable'] as bool? ?? true,
    isFeatured:  m['isFeatured'] as bool? ?? false,
    stock:       (m['stock'] as num?)?.toInt() ?? 0,
    description_ur: m['description_ur']?.toString() ?? '',
    name_ur: m['name_ur']?.toString() ?? '',
    brand: m['brand']?.toString() ?? '',
    brand_ur: m['brand_ur']?.toString() ?? '',
    discountPercent: _parseDiscountPercent(m['discountPercent']),
  );

  Map<String, dynamic> toMap() => {
    'name':        name,
    'price':       price,
    'discountPercent': discountPercent,
    'stock':       stock,
    'unit':        unit,
    'description': description,
    'description_ur': description_ur,
    'name_ur': name_ur,
    'brand': brand,
    'brand_ur': brand_ur,
    'isAvailable': isAvailable,
    'isFeatured':  isFeatured,
    'category':    categoryId,
    'imageId':     imageId,
    'releaseDate': DateTime.now().toIso8601String(),
  };
}
