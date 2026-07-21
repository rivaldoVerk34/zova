// ============================================================
// ZOVA — lib/core/providers/cart_provider.dart
// ============================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/cart.dart';
import '../api/zova_api.dart';

final cartProvider = AsyncNotifierProvider<CartNotifier, Cart>(
  CartNotifier.new,
);

class CartNotifier extends AsyncNotifier<Cart> {
  ZovaApi get _api => ref.read(zovaApiProvider);

  @override
  Future<Cart> build() => _fetchCart();

  Future<Cart> _fetchCart() async {
    final data = await _api.getCart();
    return Cart.fromJson(data);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchCart);
  }

  Future<void> addItem(String variantId, {int quantity = 1}) async {
    await _api.addToCart(variantId, quantity);
    await refresh();
  }

  Future<void> updateQuantity(String itemId, int quantity) async {
    if (state.value != null) {
      state = AsyncData(Cart(
        cartId    : state.value!.cartId,
        itemCount : state.value!.itemCount,
        total     : state.value!.total,
        items     : state.value!.items.map((item) {
          if (item.itemId == itemId) return item.copyWith(quantity: quantity);
          return item;
        }).toList(),
      ));
    }
    await _api.updateCartItem(itemId, quantity);
    await refresh();
  }

  Future<void> removeItem(String itemId) async {
    if (state.value != null) {
      final prev = state.value!;
      state = AsyncData(Cart(
        cartId    : prev.cartId,
        items     : prev.items.where((i) => i.itemId != itemId).toList(),
        itemCount : prev.itemCount - 1,
        total     : prev.items
            .where((i) => i.itemId != itemId)
            .fold(0.0, (s, i) => s + i.subtotal),
      ));
    }
    await _api.removeFromCart(itemId);
    await refresh();
  }

  Future<void> clearCart() async {
    await _api.clearCart();
    await refresh();
  }
}
