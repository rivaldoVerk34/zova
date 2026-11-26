class OrderItem {
  final String id;
  final String productName;
  final Map<String, dynamic> variantInfo;
  final double unitPrice;
  final int quantity;
  final double subtotal;

  const OrderItem({
    required this.id,
    required this.productName,
    required this.variantInfo,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
  });

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        id          : j['id'],
        productName : j['product_name'],
        variantInfo : Map<String, dynamic>.from(j['variant_info'] ?? {}),
        unitPrice   : double.parse(j['unit_price'].toString()),
        quantity    : j['quantity'],
        subtotal    : double.parse(j['subtotal'].toString()),
      );

  String get variantLabel {
    final parts = [variantInfo['size'], variantInfo['color']]
        .where((e) => e != null && e.toString().isNotEmpty)
        .toList();
    return parts.join(' • ');
  }
}

class OrderStatusHistory {
  final String status;
  final String? note;
  final DateTime createdAt;

  const OrderStatusHistory({
    required this.status,
    this.note,
    required this.createdAt,
  });

  factory OrderStatusHistory.fromJson(Map<String, dynamic> j) => OrderStatusHistory(
        status    : j['status'],
        note      : j['note'],
        createdAt : DateTime.parse(j['created_at']),
      );
}

class ShippingAddress {
  final String name;
  final String phone;
  final String address;
  final String city;

  const ShippingAddress({
    required this.name,
    required this.phone,
    required this.address,
    required this.city,
  });

  factory ShippingAddress.fromJson(Map<String, dynamic> j) => ShippingAddress(
        name    : j['name'] ?? '',
        phone   : j['phone'] ?? '',
        address : j['address'] ?? '',
        city    : j['city'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'name'    : name,
        'phone'   : phone,
        'address' : address,
        'city'    : city,
      };
}

class Order {
  final String id;
  final String status;
  final double total;
  final String currencyCode;
  final ShippingAddress shippingAddress;
  final String? note;
  final int itemCount;
  final List<OrderItem> items;
  final List<OrderStatusHistory> history;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Order({
    required this.id,
    required this.status,
    required this.total,
    this.currencyCode = 'XOF',
    required this.shippingAddress,
    this.note,
    required this.itemCount,
    this.items = const [],
    this.history = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id              : j['id'],
        status          : j['status'],
        total           : double.parse(j['total'].toString()),
        currencyCode    : (j['currency_code'] ?? j['currency'] ?? 'XOF').toString(),
        shippingAddress : ShippingAddress.fromJson(
            Map<String, dynamic>.from(j['shipping_address'] ?? {})),
        note            : j['note'],
        itemCount       : j['item_count'] != null
            ? int.parse(j['item_count'].toString())
            : (j['items'] as List?)?.length ?? 0,
        items           : (j['items'] as List? ?? [])
            .map((i) => OrderItem.fromJson(i)).toList(),
        history         : (j['history'] as List? ?? [])
            .map((h) => OrderStatusHistory.fromJson(h)).toList(),
        createdAt       : DateTime.parse(j['created_at']),
        updatedAt       : DateTime.parse(j['updated_at']),
      );

  String get statusLabel {
    const labels = {
      'pending'    : 'En attente',
      'paid'       : 'Payé',
      'processing' : 'En préparation',
      'shipped'    : 'Expédié',
      'delivered'  : 'Livré',
      'cancelled'  : 'Annulé',
      'refunded'   : 'Remboursé',
    };
    return labels[status] ?? status;
  }

  bool get canBeCancelled => status == 'pending';
  // Statuts où les fonds sont encore en escrow : l'acheteur peut confirmer réception.
  bool get canConfirmReceipt => ['paid', 'processing', 'shipped'].contains(status);
  bool get isActive => !['cancelled', 'refunded', 'delivered'].contains(status);
}
