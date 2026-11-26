import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/providers/cart_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../models/product.dart';

// ── Fonction utilitaire pour ouvrir le sheet ─────────────────
Future<void> showAddToCartSheet(BuildContext context, String productId) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AddToCartSheet(productId: productId),
  );
}

class AddToCartSheet extends ConsumerStatefulWidget {
  final String productId;
  const AddToCartSheet({super.key, required this.productId});

  @override
  ConsumerState<AddToCartSheet> createState() => _AddToCartSheetState();
}

class _AddToCartSheetState extends ConsumerState<AddToCartSheet> {
  Product? _product;
  bool     _loading       = true;
  bool     _addingToCart  = false;
  int      _qty           = 1;
  String?  _selectedVariantId;
  String?  _error;
  bool     _added         = false;

  @override
  void initState() { super.initState(); _loadProduct(); }

  Future<void> _loadProduct() async {
    try {
      final data = await ref.read(zovaApiProvider).getProductDetail(widget.productId);
      if (mounted) setState(() {
        _product = Product.fromJson(data);
        final inStock = _product!.variants.where((v) => v.inStock).toList();
        if (inStock.isNotEmpty) _selectedVariantId = inStock.first.id;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _error = 'Impossible de charger le produit'; _loading = false; });
    }
  }

  Future<void> _addToCart() async {
    if (_addingToCart || _product == null) return;
    final variantId = _selectedVariantId;
    if (variantId == null && _product!.variants.isNotEmpty) {
      setState(() => _error = 'Veuillez sélectionner une variante');
      return;
    }
    final targetId = variantId ?? widget.productId;
    setState(() { _addingToCart = true; _error = null; });
    try {
      await ref.read(cartProvider.notifier).addItem(targetId, quantity: _qty);
      if (mounted) setState(() { _added = true; _addingToCart = false; });
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _addingToCart = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: ZovaColors.bg2,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(color: ZovaColors.bg4, borderRadius: BorderRadius.circular(2))),

        if (_loading) const Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2),
        )
        else if (_product == null) Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Text(_error ?? 'Produit introuvable', style: const TextStyle(color: Colors.white)),
        )
        else ...[
          // Produit info
          Row(children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: ZovaColors.bg3,
                borderRadius: BorderRadius.circular(14),
                image: _product!.primaryImageUrl != null
                  ? DecorationImage(image: NetworkImage(_product!.primaryImageUrl!), fit: BoxFit.cover)
                  : null,
              ),
              child: _product!.primaryImageUrl == null
                ? const Center(child: Text('🛍️', style: TextStyle(fontSize: 32))) : null,
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_product!.name,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              ShaderMask(
                shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                child: Text(CurrencyFormatter.format(_product!.displayPrice, currencyCode: _product!.currencyCode),
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              if (!_product!.hasStock)
                const Text('Rupture de stock', style: TextStyle(color: ZovaColors.error, fontSize: 12)),
            ])),
          ]),

          // Variantes
          if (_product!.variants.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Align(alignment: Alignment.centerLeft,
              child: Text('Variante', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600))),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: _product!.variants.map((v) {
              final selected = _selectedVariantId == v.id;
              final label = [v.size, v.color].where((e) => e != null && e.isNotEmpty).join(' • ');
              return GestureDetector(
                onTap: v.inStock ? () => setState(() => _selectedVariantId = v.id) : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? ZovaColors.primary.withOpacity(0.15) : ZovaColors.bg3,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: selected ? ZovaColors.primary : (v.inStock ? ZovaColors.bg4 : ZovaColors.bg4.withOpacity(0.3))),
                  ),
                  child: Text(
                    label.isNotEmpty ? label : 'Option ${_product!.variants.indexOf(v) + 1}',
                    style: TextStyle(
                      color: !v.inStock ? ZovaColors.text3Dark : selected ? ZovaColors.primary : Colors.white,
                      fontSize: 13, fontWeight: FontWeight.w500,
                      decoration: !v.inStock ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              );
            }).toList()),
          ],

          // Quantité
          const SizedBox(height: 20),
          Row(children: [
            const Text('Quantité', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            const Spacer(),
            Container(
              decoration: BoxDecoration(color: ZovaColors.bg3, borderRadius: BorderRadius.circular(12), border: Border.all(color: ZovaColors.bg4)),
              child: Row(children: [
                GestureDetector(
                  onTap: () { if (_qty > 1) setState(() => _qty--); },
                  child: Container(width: 40, height: 40,
                    child: Icon(Icons.remove_rounded, color: _qty > 1 ? Colors.white : ZovaColors.text3Dark, size: 18)),
                ),
                SizedBox(width: 32, child: Center(
                  child: Text('$_qty', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)))),
                GestureDetector(
                  onTap: () => setState(() => _qty++),
                  child: Container(width: 40, height: 40, child: const Icon(Icons.add_rounded, color: Colors.white, size: 18)),
                ),
              ]),
            ),
          ]),

          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: ZovaColors.error.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.error_outline, color: ZovaColors.error, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 12))),
              ]),
            ),
          ],

          const SizedBox(height: 20),

          Row(children: [
            GestureDetector(
              onTap: () { Navigator.pop(context); context.push('/product/${widget.productId}'); },
              child: Container(
                width: 52, height: 52,
                decoration: BoxDecoration(color: ZovaColors.bg3, borderRadius: BorderRadius.circular(14), border: Border.all(color: ZovaColors.bg4)),
                child: const Icon(Icons.visibility_outlined, color: Colors.white, size: 22),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: GestureDetector(
              onTap: (_addingToCart || !_product!.hasStock) ? null : _addToCart,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: _added ? const LinearGradient(colors: [ZovaColors.success, ZovaColors.success])
                    : (!_product!.hasStock ? null : ZovaColors.gradientPrimary),
                  color: !_product!.hasStock ? ZovaColors.bg4 : null,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _product!.hasStock && !_added ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))] : null,
                ),
                child: Center(child: _addingToCart
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(_added ? Icons.check_rounded : Icons.shopping_cart_outlined, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        _added ? 'Ajouté !' : !_product!.hasStock ? 'Rupture de stock' : 'Ajouter au panier',
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ]),
                ),
              ),
            )),
          ]),

          if (_added) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () { Navigator.pop(context); context.push('/cart'); },
              child: const Center(child: Text('Voir le panier →',
                style: TextStyle(color: ZovaColors.primary, fontSize: 14, fontWeight: FontWeight.w600))),
            ),
          ],
        ],
      ]),
    );
  }
}