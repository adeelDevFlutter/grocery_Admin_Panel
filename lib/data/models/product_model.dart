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
  final String region;
  final String regionName;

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
    this.region = 'PK',
    this.regionName = 'Pakistan',
  });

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
    region: m['region']?.toString() ?? 'PK',
    regionName: m['regionName']?.toString() ?? 'Pakistan',
  );

  Map<String, dynamic> toMap() => {
    'name':        name,
    'price':       price,
    'stock':       stock,
    'unit':        unit,
    'description': description,
    'description_ur': description_ur,
    'name_ur': name_ur,
    'brand': brand,
    'brand_ur': brand_ur,
    'region': region,
    'regionName': regionName,
    'isAvailable': isAvailable,
    'isFeatured':  isFeatured,
    'category':    categoryId,
    'imageId':     imageId,
    'releaseDate': DateTime.now().toIso8601String(),
  };
}
