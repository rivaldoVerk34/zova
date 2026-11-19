// ============================================================
// ZOVA — lib/core/providers/order_provider.dart
// ============================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/order.dart';
import '../api/zova_api.dart';

final ordersProvider = AsyncNotifierProvider<OrdersNotifier, List<Order>>(
  OrdersNotifier.new,
);

class OrdersNotifier extends AsyncNotifier<List<Order>> {
  ZovaApi get _api => ref.read(zovaApiProvider);

  @override
  Future<List<Order>> build() => _fetchOrders();

  Future<List<Order>> _fetchOrders({String? status}) async {
    final data = await _api.getOrders(status: status);
    final list = data['data'] as List? ?? [];
    return list.map((o) => Order.fromJson(o)).toList();
  }

  Future<void> refresh({String? status}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchOrders(status: status));
  }

  Future<Order> createOrder({
    required ShippingAddress shippingAddress,
    String? note,
  }) async {
    final data = await _api.createOrder(
      shippingAddress: shippingAddress.toJson(),
      note: note,
    );
    final order = Order.fromJson(data);
    state = AsyncData([order, ...state.value ?? []]);
    return order;
  }

  Future<void> cancelOrder(String orderId) async {
    await _api.cancelOrder(orderId);
    await refresh();
  }

  Future<void> confirmReceipt(String orderId) async {
    await _api.confirmReceipt(orderId);
    await refresh();
  }

  Future<void> fileDispute(String orderId, String reason) async {
    await _api.fileDispute(orderId, reason);
    await refresh();
  }
}

final orderDetailProvider = FutureProvider.family<Order, String>((ref, orderId) async {
  final api = ref.read(zovaApiProvider);
  final data = await api.getOrder(orderId);
  return Order.fromJson(data);
});
