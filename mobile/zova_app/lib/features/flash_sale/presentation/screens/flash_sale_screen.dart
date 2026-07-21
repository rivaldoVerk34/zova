import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

final _flashSalesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  return ref.read(zovaApiProvider).getFlashSales();
});

class FlashSaleScreen extends ConsumerWidget {
  const FlashSaleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_flashSalesProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(child: Column(children: [
        // Header
        Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), child: Row(children: [
          GestureDetector(onTap: () => Navigator.pop(context),
            child: Container(width: 40, height: 40,
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18))),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Text('⚡', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 6),
              ShaderMask(shaderCallback: (b) => const LinearGradient(colors: [Color(0xFFFF6B00), Color(0xFFFF0050)]).createShader(b),
                child: const Text('Flash Sales', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
            ]),
            Text('Offres limitées — Dépêche-toi !', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
          ]),
        ])),

        Expanded(child: async.when(
          loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFFFF6B00), strokeWidth: 2)),
          error: (_, __) => const Center(child: Text('Erreur', style: TextStyle(color: Colors.white))),
          data: (sales) => sales.isEmpty
            ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('⚡', style: TextStyle(fontSize: 64)),
                const SizedBox(height: 16),
                const Text('Aucune flash sale active', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text('Reviens bientôt !', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
              ]))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: sales.length,
                itemBuilder: (_, i) => _FlashSaleCard(sale: sales[i] as Map<String,dynamic>),
              ),
        )),
      ])),
    );
  }
}

class _FlashSaleCard extends StatefulWidget {
  final Map<String,dynamic> sale;
  const _FlashSaleCard({required this.sale});
  @override State<_FlashSaleCard> createState() => _FlashSaleCardState();
}

class _FlashSaleCardState extends State<_FlashSaleCard> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _calcRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() => _calcRemaining()); });
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  void _calcRemaining() {
    try {
      final endsAt = DateTime.parse(widget.sale['ends_at'] as String).toLocal();
      final diff = endsAt.difference(DateTime.now());
      _remaining = diff.isNegative ? Duration.zero : diff;
    } catch (_) { _remaining = Duration.zero; }
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final sale = widget.sale;
    final title       = sale['title']            as String? ?? '';
    final salePrice   = double.tryParse(sale['sale_price']?.toString()     ?? '0') ?? 0;
    final origPrice   = double.tryParse(sale['original_price']?.toString() ?? '0') ?? 0;
    final discount    = int.tryParse(sale['discount_percent']?.toString()   ?? '0') ?? 0;
    final stockLimit  = int.tryParse(sale['stock_limit']?.toString()        ?? '100') ?? 100;
    final soldCount   = int.tryParse(sale['sold_count']?.toString()         ?? '0') ?? 0;
    final remaining   = stockLimit - soldCount;
    final stockPct    = stockLimit > 0 ? soldCount / stockLimit : 0.0;
    final productId   = sale['product_id'] as String? ?? '';
    final images      = sale['images'];
    String? img;
    if (images is List && images.isNotEmpty) img = images[0] as String?;

    final h = _remaining.inHours;
    final m = _remaining.inMinutes % 60;
    final s = _remaining.inSeconds % 60;
    final isUrgent = _remaining.inHours < 2;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF0E0E18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isUrgent ? const Color(0xFFFF0050).withOpacity(0.5) : const Color(0xFF1e1e2e)),
        boxShadow: isUrgent ? [BoxShadow(color: const Color(0xFFFF0050).withOpacity(0.15), blurRadius: 20)] : [],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Image produit
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: Stack(children: [
            SizedBox(height: 200, width: double.infinity,
              child: img != null
                ? Image.network(img, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: const Color(0xFF131320), child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 48)))))
                : Container(color: const Color(0xFF131320), child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 48))))),

            // Badge discount
            Positioned(top: 14, left: 14, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFF6B00), Color(0xFFFF0050)]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: const Color(0xFFFF0050).withOpacity(0.4), blurRadius: 12)],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('⚡', style: TextStyle(fontSize: 12)),
                const SizedBox(width: 4),
                Text('-$discount%', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
              ]),
            )),

            // Countdown
            Positioned(top: 14, right: 14, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.75),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isUrgent ? const Color(0xFFFF0050).withOpacity(0.6) : Colors.white12),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.timer_outlined, color: isUrgent ? const Color(0xFFFF0050) : Colors.white70, size: 13),
                const SizedBox(width: 5),
                Text('${_pad(h)}:${_pad(m)}:${_pad(s)}',
                  style: TextStyle(color: isUrgent ? const Color(0xFFFF0050) : Colors.white, fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
              ]),
            )),
          ]),
        ),

        Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 10),

          // Prix
          Row(children: [
            ShaderMask(
              shaderCallback: (b) => const LinearGradient(colors: [Color(0xFFFF6B00), Color(0xFFFF0050)]).createShader(b),
              child: Text('\$${salePrice.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
            const SizedBox(width: 10),
            Text('\$${origPrice.toStringAsFixed(2)}', style: const TextStyle(color: Colors.grey, fontSize: 15, decoration: TextDecoration.lineThrough)),
            const Spacer(),
            Text('$remaining restants', style: TextStyle(color: remaining < 10 ? const Color(0xFFFF0050) : ZovaColors.text2Dark, fontSize: 12, fontWeight: FontWeight.w600)),
          ]),

          const SizedBox(height: 10),

          // Barre stock
          ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
            value: stockPct, minHeight: 6,
            backgroundColor: const Color(0xFF1e1e2e),
            valueColor: AlwaysStoppedAnimation(stockPct > 0.7 ? const Color(0xFFFF0050) : const Color(0xFFFF6B00)),
          )),
          const SizedBox(height: 4),
          Text('$soldCount/$stockLimit vendus', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),

          const SizedBox(height: 14),

          // Bouton
          GestureDetector(
            onTap: () => context.push('/product/$productId'),
            child: Container(
              width: double.infinity, height: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFF6B00), Color(0xFFFF0050)]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: const Color(0xFFFF0050).withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: const Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('⚡', style: TextStyle(fontSize: 18)),
                SizedBox(width: 8),
                Text('Acheter maintenant', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
              ])),
            ),
          ),
        ])),
      ]),
    );
  }
}
