class Product {
  final String id;
  final String title;
  final String? description;
  final double basePrice;
  final double? comparePrice;
  final double? averageRating;
  final int? reviewCount;
  final int? totalSold;
  final String? primaryImage;
  final String? status;
  final int? totalStock;

  Product({
    required this.id,
    required this.title,
    this.description,
    required this.basePrice,
    this.comparePrice,
    this.averageRating,
    this.reviewCount,
    this.totalSold,
    this.primaryImage,
    this.status,
    this.totalStock,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'].toString(),
      title: json['title']?.toString() ?? 'Sans titre',
      description: json['description']?.toString(),
      basePrice: double.tryParse(json['base_price']?.toString() ?? '0') ?? 0.0,
      comparePrice: json['compare_price'] != null
          ? double.tryParse(json['compare_price'].toString())
          : null,
      averageRating: json['average_rating'] != null
          ? double.tryParse(json['average_rating'].toString())
          : null,
      reviewCount: json['review_count'] != null
          ? int.tryParse(json['review_count'].toString())
          : null,
      totalSold: json['total_sold'] != null
          ? int.tryParse(json['total_sold'].toString())
          : null,
      primaryImage: json['primary_image']?.toString(),
      status: json['status']?.toString(),
      totalStock: json['total_stock'] != null
          ? int.tryParse(json['total_stock'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'base_price': basePrice,
    'compare_price': comparePrice,
    'average_rating': averageRating,
    'review_count': reviewCount,
    'total_sold': totalSold,
    'primary_image': primaryImage,
    'status': status,
    'total_stock': totalStock,
  };
}
