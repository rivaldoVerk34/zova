import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/order_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../models/order.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});
  @override ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _filters  = ['Toutes', 'En attente', 'En cours', 'Livrées', 'Annulées'];
  final _statuses = [null, 'pending', 'processing', 'delivered', 'cancelled'];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _filters.length, vsync: this);
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(child: Column(children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(width: 40, height: 40,
                decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18)),
            ),
            const SizedBox(width: 14),
            ShaderMask(
              shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
              child: const Text('Mes commandes', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne', letterSpacing: -0.5)),
            ),
          ]),
        ),

        // Tabs
        Container(
          height: 42,
          margin: const EdgeInsets.only(bottom: 12),
          child: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            labelColor: Colors.white,
            unselectedLabelColor: ZovaColors.text3Dark,
            labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            indicator: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            tabs: _filters.map((f) => Tab(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Text(f)))).toList(),
          ),
        ),

        Expanded(child: TabBarView(
          controller: _tabs,
          children: _statuses.map((s) => _OrderList(statusFilter: s)).toList(),
        )),
      ])),
    );
  }
}

class _OrderList extends ConsumerWidget {
  final String? statusFilter;
  const _OrderList({this.statusFilter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersProvider);
    return ordersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)),
      error: (e, _) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('😕', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 12),
        Text('Erreur de chargement', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => ref.read(ordersProvider.notifier).refresh(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12)),
            child: const Text('Réessayer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ),
      ])),
      data: (orders) {
        final filtered = statusFilter == null
            ? orders
            : orders.where((o) => o.status == statusFilter).toList();

        if (filtered.isEmpty) {
          return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 90, height: 90,
              decoration: BoxDecoration(color: ZovaColors.primary.withOpacity(0.08), shape: BoxShape.circle, border: Border.all(color: ZovaColors.primary.withOpacity(0.2))),
              child: const Center(child: Text('📦', style: TextStyle(fontSize: 40)))),
            const SizedBox(height: 18),
            const Text('Aucune commande', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Tes commandes apparaîtront ici', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
          ]));
        }

        return RefreshIndicator(
          onRefresh: () => ref.read(ordersProvider.notifier).refresh(),
          color: ZovaColors.primary, backgroundColor: const Color(0xFF0E0E18),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _OrderCard(order: filtered[i]),
          ),
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  Color get _statusColor {
    switch (order.status) {
      case 'delivered': return ZovaColors.success;
      case 'cancelled': case 'refunded': return ZovaColors.error;
      case 'shipped': return const Color(0xFF00B4D8);
      default: return ZovaColors.gold;
    }
  }

  IconData get _statusIcon {
    switch (order.status) {
      case 'delivered': return Icons.check_circle_rounded;
      case 'cancelled': case 'refunded': return Icons.cancel_rounded;
      case 'shipped': return Icons.local_shipping_rounded;
      default: return Icons.schedule_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/order/${order.id}'),
      child: Container(
        decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [
              Container(width: 32, height: 32,
                decoration: BoxDecoration(color: _statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                child: Icon(_statusIcon, color: _statusColor, size: 16)),
              const SizedBox(width: 10),
              Text('#${order.id.substring(0, 8).toUpperCase()}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
            ]),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: _statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20), border: Border.all(color: _statusColor.withOpacity(0.3))),
              child: Text(order.statusLabel, style: TextStyle(color: _statusColor, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 12),
          Text('${order.itemCount} article${order.itemCount > 1 ? 's' : ''}',
            style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            ShaderMask(
              shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
              child: Text(CurrencyFormatter.format(order.total, currencyCode: order.currencyCode),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17, fontFamily: 'Syne')),
            ),
            Text(
              '${order.createdAt.day.toString().padLeft(2, '0')}/${order.createdAt.month.toString().padLeft(2, '0')}/${order.createdAt.year}',
              style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12),
            ),
          ]),
        ]),
      ),
    );
  }
}
