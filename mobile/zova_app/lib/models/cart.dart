// ============================================================
// ZOVA — lib/models/cart.dart
// ============================================================

class CartItem {
  final String itemId;
  final String variantId;
  final String productId;
  final String productName;
  final String? imageUrl;
  final String? size;
  final String? color;
  final double unitPrice;
  final double subtotal;
  final int quantity;
  final int stock;
  final bool stockWarning;
  final bool available;

  const CartItem({
    required this.itemId,
    required this.variantId,
    required this.productId,
    required this.productName,
    this.imageUrl,
    this.size,
    this.color,
    required this.unitPrice,
    required this.subtotal,
    required this.quantity,
    required this.stock,
    required this.stockWarning,
    required this.available,
  });

  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
        itemId      : j['item_id'],
        variantId   : j['variant_id'],
        productId   : j['product_id'],
        productName : j['product_name'],
        imageUrl    : j['image_url'],
        size        : j['size'],
        color       : j['color'],
        unitPrice   : double.parse(j['unit_price'].toString()),
        subtotal    : double.parse(j['subtotal'].toString()),
        quantity    : j['quantity'],
        stock       : j['stock'],
        stockWarning: j['stock_warning'] ?? false,
        available   : j['available'] ?? true,
      );

  /// Label affiché pour la variante (ex: "M • Rouge")
  String get variantLabel {
    final parts = [size, color].where((e) => e != null && e.isNotEmpty).toList();
    return parts.join(' • ');
  }

  CartItem copyWith({int? quantity}) => CartItem(
        itemId      : itemId,
        variantId   : variantId,
        productId   : productId,
        productName : productName,
        imageUrl    : imageUrl,
        size        : size,
        color       : color,
        unitPrice   : unitPrice,
        subtotal    : quantity != null ? unitPrice * quantity : subtotal,
        quantity    : quantity ?? this.quantity,
        stock       : stock,
        stockWarning: quantity != null ? quantity > stock : stockWarning,
        available   : available,
      );
}

class Cart {
  final String cartId;
  final List<CartItem> items;
  final int itemCount;
  final double total;

  const Cart({
    required this.cartId,
    required this.items,
    required this.itemCount,
    required this.total,
  });

  factory Cart.fromJson(Map<String, dynamic> j) => Cart(
        cartId    : j['cart_id'],
        items     : (j['items'] as List).map((i) => CartItem.fromJson(i)).toList(),
        itemCount : j['item_count'],
        total     : double.parse(j['total'].toString()),
      );

  bool get isEmpty => items.isEmpty;
  bool get hasWarnings => items.any((i) => i.stockWarning || !i.available);
}