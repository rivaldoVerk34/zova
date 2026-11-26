import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/order_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../models/order.dart';

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailProvider(orderId));
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(child: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)),
        error: (e, _) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('❌', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text('$e', style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
        ])),
        data: (order) => Column(children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(width: 40, height: 40,
                  decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18)),
              ),
              const SizedBox(width: 14),
              const Text('Détail commande', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
            ]),
          ),

          Expanded(child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _StatusCard(order: order),
              const SizedBox(height: 16),
              _ItemsCard(items: order.items, currencyCode: order.currencyCode),
              const SizedBox(height: 16),
              _ShippingCard(address: order.shippingAddress),
              const SizedBox(height: 16),
              _TimelineCard(history: order.history),
              const SizedBox(height: 16),
              _TotalCard(order: order),
              if (order.canConfirmReceipt) ...[
                const SizedBox(height: 16),
                _ConfirmReceiptButton(orderId: order.id),
                const SizedBox(height: 10),
                _DisputeButton(orderId: order.id),
              ],
              if (order.canBeCancelled) ...[
                const SizedBox(height: 16),
                _CancelButton(orderId: order.id),
              ],
            ]),
          )),
        ]),
      )),
    );
  }
}

// ── Status Card ────────────────────────────────────────────────
class _StatusCard extends StatelessWidget {
  final Order order;
  const _StatusCard({required this.order});

  Color get _color {
    switch (order.status) {
      case 'delivered': return ZovaColors.success;
      case 'cancelled': case 'refunded': return ZovaColors.error;
      case 'shipped': return const Color(0xFF00B4D8);
      default: return ZovaColors.gold;
    }
  }

  IconData get _icon {
    switch (order.status) {
      case 'delivered': return Icons.check_circle_rounded;
      case 'cancelled': case 'refunded': return Icons.cancel_rounded;
      case 'shipped': return Icons.local_shipping_rounded;
      default: return Icons.schedule_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [_color.withOpacity(0.15), _color.withOpacity(0.05)]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _color.withOpacity(0.3)),
      ),
      child: Column(children: [
        Container(width: 56, height: 56,
          decoration: BoxDecoration(color: _color.withOpacity(0.15), shape: BoxShape.circle, border: Border.all(color: _color.withOpacity(0.4))),
          child: Icon(_icon, color: _color, size: 28)),
        const SizedBox(height: 14),
        Text(order.statusLabel, style: TextStyle(color: _color, fontWeight: FontWeight.w800, fontSize: 18, fontFamily: 'Syne')),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(8)),
          child: Text('#${order.id.substring(0, 8).toUpperCase()}',
            style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
        ),
      ]),
    );
  }
}

// ── Items Card ─────────────────────────────────────────────────
class _ItemsCard extends StatelessWidget {
  final List<OrderItem> items;
  final String currencyCode;
  const _ItemsCard({required this.items, this.currencyCode = 'XOF'});

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Articles', icon: Icons.shopping_bag_outlined,
      child: Column(children: items.map((item) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Container(width: 44, height: 44,
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(10)),
            child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 20)))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.productName, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            if (item.variantLabel.isNotEmpty)
              Text(item.variantLabel, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
          ])),
          Text('x${item.quantity}', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
          const SizedBox(width: 14),
          Text(CurrencyFormatter.format(item.subtotal, currencyCode: currencyCode),
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
        ]),
      )).toList()),
    );
  }
}

// ── Shipping Card ──────────────────────────────────────────────
class _ShippingCard extends StatelessWidget {
  final ShippingAddress address;
  const _ShippingCard({required this.address});

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Livraison', icon: Icons.local_shipping_outlined,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _InfoRow(icon: Icons.person_outline_rounded, text: address.name),
        _InfoRow(icon: Icons.phone_outlined, text: address.phone),
        _InfoRow(icon: Icons.location_on_outlined, text: address.address),
        _InfoRow(icon: Icons.location_city_outlined, text: address.city),
      ]),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon; final String text;
  const _InfoRow({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Icon(icon, size: 16, color: ZovaColors.text3Dark),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 14))),
    ]),
  );
}

// ── Timeline Card ──────────────────────────────────────────────
class _TimelineCard extends StatelessWidget {
  final List<OrderStatusHistory> history;
  const _TimelineCard({required this.history});

  @override
  Widget build(BuildContext context) {
    final list = history.reversed.toList();
    return _Card(
      title: 'Suivi de commande', icon: Icons.timeline_rounded,
      child: Column(children: List.generate(list.length, (i) {
        final h = list[i];
        final isFirst = i == 0;
        final isLast = i == list.length - 1;
        return IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [
            Container(width: 12, height: 12,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                gradient: isFirst ? ZovaColors.gradientPrimary : null,
                color: isFirst ? null : const Color(0xFF1e1e2e),
                shape: BoxShape.circle,
                border: isFirst ? null : Border.all(color: ZovaColors.text3Dark, width: 1.5),
              ),
            ),
            if (!isLast) Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 2),
              color: isFirst ? ZovaColors.primary.withOpacity(0.4) : const Color(0xFF1e1e2e))),
          ]),
          const SizedBox(width: 14),
          Expanded(child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(h.status, style: TextStyle(color: isFirst ? Colors.white : ZovaColors.text2Dark,
                fontWeight: FontWeight.w700, fontSize: 14)),
              if (h.note != null) ...[
                const SizedBox(height: 2),
                Text(h.note!, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
              ],
              const SizedBox(height: 2),
              Text('${h.createdAt.day}/${h.createdAt.month}/${h.createdAt.year}',
                style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
            ]),
          )),
        ]));
      })),
    );
  }
}

// ── Total Card ─────────────────────────────────────────────────
class _TotalCard extends StatelessWidget {
  final Order order;
  const _TotalCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [ZovaColors.primary.withOpacity(0.15), ZovaColors.secondary.withOpacity(0.08)]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ZovaColors.primary.withOpacity(0.3)),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Total payé', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
        ShaderMask(
          shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
          child: Text(CurrencyFormatter.format(order.total, currencyCode: order.currencyCode),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20, fontFamily: 'Syne')),
        ),
      ]),
    );
  }
}

// ── Confirm Receipt Button ───────────────────────────────────────
class _ConfirmReceiptButton extends ConsumerWidget {
  final String orderId;
  const _ConfirmReceiptButton({required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () async {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF0E0E18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Confirmer la réception ?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            content: Text('Le paiement sera libéré au vendeur. Cette action est irréversible.', style: TextStyle(color: ZovaColors.text2Dark)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false),
                child: Text('Annuler', style: TextStyle(color: ZovaColors.text2Dark))),
              GestureDetector(
                onTap: () => Navigator.pop(ctx, true),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(10)),
                  child: const Text('Oui, confirmer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        );
        if (confirm == true && context.mounted) {
          await ref.read(ordersProvider.notifier).confirmReceipt(orderId);
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Container(
        width: double.infinity, padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: ZovaColors.gradientPrimary,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Center(child: Text('Confirmer la réception',
          style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700))),
      ),
    );
  }
}


// ── Dispute Button ────────────────────────────────────────────
class _DisputeButton extends ConsumerStatefulWidget {
  final String orderId;
  const _DisputeButton({required this.orderId});

  @override
  ConsumerState<_DisputeButton> createState() => _DisputeButtonState();
}

class _DisputeButtonState extends ConsumerState<_DisputeButton> {
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        _reasonCtrl.clear();
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF0E0E18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Signaler un litige', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Explique le problème rencontré avec cette commande.', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
              const SizedBox(height: 12),
              TextField(
                controller: _reasonCtrl,
                maxLines: 3,
                maxLength: 500,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Ex : produit non reçu, article différent de la description...',
                  hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 13),
                  filled: true, fillColor: const Color(0xFF131320),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false),
                child: Text('Annuler', style: TextStyle(color: ZovaColors.text2Dark))),
              GestureDetector(
                onTap: () {
                  if (_reasonCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx, true);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: ZovaColors.error, borderRadius: BorderRadius.circular(10)),
                  child: const Text('Signaler', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        );
        if (confirmed == true && context.mounted) {
          await ref.read(ordersProvider.notifier).fileDispute(widget.orderId, _reasonCtrl.text.trim());
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Container(
        width: double.infinity, padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ZovaColors.error.withOpacity(0.4)),
        ),
        child: Center(child: Text('Signaler un problème',
          style: TextStyle(color: ZovaColors.error.withOpacity(0.9), fontSize: 14, fontWeight: FontWeight.w600))),
      ),
    );
  }
}

// ── Cancel Button ──────────────────────────────────────────────
class _CancelButton extends ConsumerWidget {
  final String orderId;
  const _CancelButton({required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () async {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF0E0E18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Annuler la commande ?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            content: Text('Cette action est irréversible.', style: TextStyle(color: ZovaColors.text2Dark)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false),
                child: Text('Non', style: TextStyle(color: ZovaColors.text2Dark))),
              GestureDetector(
                onTap: () => Navigator.pop(ctx, true),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: ZovaColors.error, borderRadius: BorderRadius.circular(10)),
                  child: const Text('Oui, annuler', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        );
        if (confirm == true && context.mounted) {
          await ref.read(ordersProvider.notifier).cancelOrder(orderId);
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Container(
        width: double.infinity, padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ZovaColors.error.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ZovaColors.error.withOpacity(0.3)),
        ),
        child: const Center(child: Text('Annuler la commande',
          style: TextStyle(color: ZovaColors.error, fontSize: 14, fontWeight: FontWeight.w700))),
      ),
    );
  }
}

// ── Generic Card ───────────────────────────────────────────────
class _Card extends StatelessWidget {
  final String title; final IconData icon; final Widget child;
  const _Card({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF1e1e2e))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: ZovaColors.primary, size: 18),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
        ]),
        Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Divider(color: const Color(0xFF1e1e2e), height: 1)),
        child,
      ]),
    );
  }
}
