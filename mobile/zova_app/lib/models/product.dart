// ============================================================
// ZOVA — lib/models/product.dart
// ============================================================

class ProductImage {
  final String id;
  final String url;
  final bool isPrimary;
  final int position;

  const ProductImage({
    required this.id,
    required this.url,
    required this.isPrimary,
    required this.position,
  });

  factory ProductImage.fromJson(Map<String, dynamic> j) => ProductImage(
        id        : j['id'],
        url       : j['url'],
        isPrimary : j['is_primary'] ?? false,
        position  : j['position'] ?? 0,
      );
}

class ProductVariant {
  final String id;
  final String? sku;
  final String? size;
  final String? color;
  final double? price;   // null = hérite du base_price
  final int stock;

  const ProductVariant({
    required this.id,
    this.sku,
    this.size,
    this.color,
    this.price,
    required this.stock,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> j) => ProductVariant(
        id    : j['id'],
        sku   : j['sku'],
        size  : j['size'],
        color : j['color'],
        price : j['price'] != null ? double.parse(j['price'].toString()) : null,
        stock : j['stock'] ?? 0,
      );

  bool get inStock => stock > 0;
}

class Product {
  final String id;
  final String name;
  final String? description;
  final double basePrice;
  final String currencyCode;
  final String status;
  final String? categoryName;
  final String? sellerName;
  final String? sellerId;
  final List<String> tags;
  final List<ProductVariant> variants;
  final List<ProductImage> images;
  final DateTime createdAt;

  const Product({
    required this.id,
    required this.name,
    this.description,
    required this.basePrice,
    this.currencyCode = 'XOF',
    required this.status,
    this.categoryName,
    this.sellerName,
    this.sellerId,
    this.tags = const [],
    this.variants = const [],
    this.images = const [],
    required this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id           : j['id'],
        name         : j['name'],
        description  : j['description'],
        basePrice    : double.parse(j['base_price'].toString()),
        currencyCode : (j['currency_code'] ?? j['currency'] ?? 'XOF').toString(),
        status       : j['status'] ?? 'active',
        categoryName : j['category_name'],
        sellerName   : j['seller_name'],
        sellerId     : j['seller_id'],
        tags         : List<String>.from(j['tags'] ?? []),
        variants     : (j['variants'] as List? ?? [])
                          .map((v) => ProductVariant.fromJson(v))
                          .toList(),
        images       : (j['images'] as List? ?? [])
                          .map((i) => ProductImage.fromJson(i))
                          .toList(),
        createdAt    : DateTime.parse(j['created_at']),
      );

  String? get primaryImageUrl =>
      images.where((i) => i.isPrimary).map((i) => i.url).firstOrNull ??
      images.map((i) => i.url).firstOrNull;

  /// Prix affiché : min des variantes s'il en existe, sinon base_price
  double get displayPrice {
    if (variants.isEmpty) return basePrice;
    final prices = variants
        .where((v) => v.inStock)
        .map((v) => v.price ?? basePrice);
    return prices.isEmpty ? basePrice : prices.reduce((a, b) => a < b ? a : b);
  }

  bool get hasStock => variants.isEmpty || variants.any((v) => v.inStock);
}