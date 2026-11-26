import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/providers/cart_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../models/product.dart';
import '../../../../core/providers/auth_provider.dart';
import '../widgets/product_qr_widget.dart';
import '../widgets/product_reviews_widget.dart';

class ProductScreen extends ConsumerStatefulWidget {
  final String productId;
  const ProductScreen({super.key, required this.productId});
  @override ConsumerState<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends ConsumerState<ProductScreen> {
  Product?  _product;
  bool      _loading    = true;
  bool      _addingCart = false;
  int       _qty        = 1;
  int       _imageIndex = 0;
  String?   _selectedVariantId;
  String?   _error;
  String?   _success;

  final _emojis = ['🛍️','👗','📱','💄','👟','⌚','🎒','💎','🌿','🎵'];
  final _grads  = [
    [const Color(0xFF1a0533), const Color(0xFF0d1a2e)],
    [const Color(0xFF0d2a1a), const Color(0xFF1a1a0d)],
    [const Color(0xFF2a0d1a), const Color(0xFF1a0533)],
    [const Color(0xFF051a2a), const Color(0xFF0d2a1a)],
  ];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final data = await ref.read(zovaApiProvider).getProductDetail(widget.productId);
      if (mounted) setState(() {
        _product = Product.fromJson(data);
        // Sélectionner la première variante en stock par défaut
        final inStock = _product!.variants.where((v) => v.inStock).toList();
        if (inStock.isNotEmpty) _selectedVariantId = inStock.first.id;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _error = 'Produit introuvable'; _loading = false; });
    }
  }

  Future<void> _addToCart() async {
    if (_addingCart) return;

    // Vérifier qu'une variante est sélectionnée
    final variantId = _selectedVariantId;
    if (variantId == null && _product!.variants.isNotEmpty) {
      setState(() => _error = 'Veuillez sélectionner une variante');
      return;
    }

    // Utiliser la première variante si pas de variantes spécifiques
    final targetId = variantId ?? widget.productId;

    setState(() { _addingCart = true; _success = null; _error = null; });
    try {
      await ref.read(cartProvider.notifier).addItem(targetId, quantity: _qty);
      if (mounted) setState(() { _success = '✅ Ajouté au panier !'; _addingCart = false; });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) setState(() => _success = null);
    } catch (e) {
      if (mounted) setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _addingCart = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)),
    );

    if (_product == null) return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      appBar: AppBar(backgroundColor: const Color(0xFF06060E), leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
        onPressed: () => Navigator.pop(context),
        tooltip: 'Retour',
      )),
      body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('😕', style: TextStyle(fontSize: 56)),
        const SizedBox(height: 16),
        Text(_error ?? 'Produit introuvable', style: const TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12)),
            child: const Text('Retour', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ),
      ])),
    );

    final p       = _product!;
    final price   = p.displayPrice;
    final hash    = p.name.hashCode.abs();
    final emoji   = _emojis[hash % _emojis.length];
    final grad    = _grads[hash % _grads.length];

    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: Column(children: [
        Expanded(child: CustomScrollView(slivers: [

          // ── App Bar avec image ──
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: const Color(0xFF06060E),
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
              ),
            ),
            actions: [
              GestureDetector(
                onTap: () {},
                child: Container(
                  margin: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                  decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                  child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.favorite_border_rounded, color: Colors.white, size: 20)),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(children: [
                // Image principale
                p.primaryImageUrl != null
                  ? Image.network(p.primaryImageUrl!, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
                  : Container(
                      decoration: BoxDecoration(gradient: LinearGradient(colors: grad, begin: Alignment.topLeft, end: Alignment.bottomRight)),
                      child: Center(child: Text(emoji, style: const TextStyle(fontSize: 100))),
                    ),
                // Gradient overlay
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
                  colors: [Colors.transparent, Color(0xAA000000)],
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                )), child: SizedBox.expand()),
                // Indicateurs images
                if (p.images.length > 1) Positioned(bottom: 16, left: 0, right: 0, child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(p.images.length, (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _imageIndex ? 20 : 6, height: 6,
                    decoration: BoxDecoration(
                      color: i == _imageIndex ? ZovaColors.primary : Colors.white38,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  )),
                )),
              ]),
            ),
          ),

          // ── Contenu ──
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // Titre
              Text(p.name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.2)),
              if (p.categoryName != null) ...[
                const SizedBox(height: 6),
                Text(p.categoryName!, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
              ],

              const SizedBox(height: 16),

              // Prix
              Row(children: [
                ShaderMask(
                  shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                  child: Text(CurrencyFormatter.format(price, currencyCode: _product!.currencyCode),
                    style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                ),
                const Spacer(),
                // Sélecteur quantité
                Container(
                  decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
                  child: Row(children: [
                    GestureDetector(
                      onTap: () { if (_qty > 1) setState(() => _qty--); },
                      child: Container(width: 36, height: 36,
                        child: Icon(Icons.remove_rounded, color: _qty > 1 ? Colors.white : ZovaColors.text3Dark, size: 18)),
                    ),
                    Container(width: 36, height: 36, alignment: Alignment.center,
                      child: Text('$_qty', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700))),
                    GestureDetector(
                      onTap: () => setState(() => _qty++),
                      child: Container(width: 36, height: 36, child: const Icon(Icons.add_rounded, color: Colors.white, size: 18)),
                    ),
                  ]),
                ),
              ]),

              const SizedBox(height: 14),

              // ── Badges de Confiance & Ancrage Local (Escrow, Vidéo Réelle, Co-Achat, Tontine) ──
              Wrap(spacing: 8, runSpacing: 8, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E5A0).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF00E5A0).withOpacity(0.3)),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.verified_user_rounded, color: Color(0xFF00E5A0), size: 14),
                    SizedBox(width: 5),
                    Text('🔒 Séquestre Escrow Garanti (QR Code)', style: TextStyle(color: Color(0xFF00E5A0), fontSize: 11, fontWeight: FontWeight.w600)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C4DFF).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF7C4DFF).withOpacity(0.3)),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.videocam_rounded, color: Color(0xFF7C4DFF), size: 14),
                    SizedBox(width: 5),
                    Text('📹 Vidéo Produit Réel Vérifiée', style: TextStyle(color: Color(0xFF7C4DFF), fontSize: 11, fontWeight: FontWeight.w600)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB300).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFFB300).withOpacity(0.3)),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.groups_rounded, color: Color(0xFFFFB300), size: 14),
                    SizedBox(width: 5),
                    Text('👥 Co-Achat Groupé (-35%)', style: TextStyle(color: Color(0xFFFFB300), fontSize: 11, fontWeight: FontWeight.w600)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF29B6F6).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF29B6F6).withOpacity(0.3)),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.savings_rounded, color: Color(0xFF29B6F6), size: 14),
                    SizedBox(width: 5),
                    Text('🏦 Tontine 4x sans frais', style: TextStyle(color: Color(0xFF29B6F6), fontSize: 11, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),

              // ── Variantes ──
              if (p.variants.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Divider(color: const Color(0xFF1e1e2e)),
                const SizedBox(height: 16),
                const Text('Variantes', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: p.variants.map((v) {
                  final selected = _selectedVariantId == v.id;
                  final label = [v.size, v.color].where((e) => e != null && e.isNotEmpty).join(' • ');
                  return GestureDetector(
                    onTap: v.inStock ? () => setState(() => _selectedVariantId = v.id) : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? ZovaColors.primary.withOpacity(0.15) : const Color(0xFF131320),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: selected ? ZovaColors.primary : (v.inStock ? const Color(0xFF1e1e2e) : const Color(0xFF1e1e2e).withOpacity(0.3))),
                      ),
                      child: Text(
                        label.isNotEmpty ? label : 'Option ${p.variants.indexOf(v) + 1}',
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

              const SizedBox(height: 20),
              const Divider(color: const Color(0xFF1e1e2e)),
              const SizedBox(height: 16),

              // Description
              const Text('Description', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(p.description?.isNotEmpty == true ? p.description! : 'Produit de qualité premium disponible sur ZOVA.',
                style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14, height: 1.6)),

              const SizedBox(height: 20),
              const Divider(color: const Color(0xFF1e1e2e)),
              const SizedBox(height: 16),

              // QR Code — visible uniquement pour le vendeur propriétaire
              Builder(builder: (context) {
                final currentUser = ref.watch(authStateProvider);
                final isOwner = currentUser != null && p.sellerId == currentUser.id;
                if (!isOwner) return const SizedBox.shrink();
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  GestureDetector(
                    onTap: () => showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      builder: (_) => Padding(
                        padding: const EdgeInsets.all(20),
                        child: ProductQrWidget(productId: p.id, productName: p.name),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF131320),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ZovaColors.primary.withOpacity(0.3)),
                      ),
                      child: Row(children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(color: ZovaColors.primary.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.qr_code_2_rounded, color: ZovaColors.primary, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('QR code produit', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                          Text('Génère et partage le QR de ce produit', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11)),
                        ])),
                        Icon(Icons.arrow_forward_ios_rounded, color: ZovaColors.text3Dark, size: 14),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: const Color(0xFF1e1e2e)),
                  const SizedBox(height: 16),
                ]);
              }),

              // Avis clients
              ProductReviewsWidget(productId: p.id),

              const SizedBox(height: 20),
              const Divider(color: const Color(0xFF1e1e2e)),
              const SizedBox(height: 16),

              // Livraison
              const Text('Livraison & Retours', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _InfoRow(Icons.local_shipping_outlined,   ZovaColors.primary,   'Livraison gratuite',   'Commandes + 20000 FCFA'),
              _InfoRow(Icons.timer_outlined,             ZovaColors.accent,    'Délai de livraison',   '3-7 jours ouvrables'),
              _InfoRow(Icons.replay_outlined,            ZovaColors.secondary, 'Retours gratuits',     '30 jours pour retourner'),
              _InfoRow(Icons.verified_user_outlined,     ZovaColors.success,   'Achat sécurisé',       'Paiement 100% sécurisé'),

              // Feedback messages
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: ZovaColors.error.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: ZovaColors.error.withOpacity(0.3))),
                  child: Row(children: [
                    const Icon(Icons.error_outline_rounded, color: ZovaColors.error, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13))),
                  ]),
                ),
              ],
              if (_success != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: ZovaColors.success.withOpacity(0.3))),
                  child: Row(children: [
                    const Icon(Icons.check_circle_outline_rounded, color: ZovaColors.success, size: 16),
                    const SizedBox(width: 8),
                    Text(_success!, style: const TextStyle(color: ZovaColors.success, fontSize: 13, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ],

              const SizedBox(height: 100),
            ]),
          )),
        ])),

        // ── Boutons achat ──
        Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 16),
          decoration: const BoxDecoration(color: const Color(0xFF0E0E18), border: Border(top: BorderSide(color: const Color(0xFF1e1e2e)))),
          child: Row(children: [
            // Total
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Total', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
              ShaderMask(
                shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                child: Text(CurrencyFormatter.format(price * _qty, currencyCode: _product!.currencyCode),
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              ),
            ]),
            const SizedBox(width: 16),
            // Bouton panier
            GestureDetector(
              onTap: _addingCart ? null : _addToCart,
              child: Container(
                width: 52, height: 52,
                decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(14), border: Border.all(color: ZovaColors.primary.withOpacity(0.4))),
                child: _addingCart
                  ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)))
                  : const Icon(Icons.shopping_cart_outlined, color: ZovaColors.primary, size: 24),
              ),
            ),
            const SizedBox(width: 10),
            // Bouton acheter
            Expanded(child: GestureDetector(
              onTap: () => context.push('/cart'),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: ZovaColors.gradientPrimary,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
                ),
                child: const Center(child: Text('Acheter maintenant', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600))),
              ),
            )),
          ]),
        ),
      ]),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon; final Color color; final String label, value;
  const _InfoRow(this.icon, this.color, this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: color, size: 18)),
      const SizedBox(width: 12),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
      const Spacer(),
      Text(value, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
    ]),
  );
}