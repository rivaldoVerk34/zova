import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});
  @override ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  Map<String,dynamic>? _cart;
  bool   _loading      = true;
  bool   _checkingOut  = false;
  String? _promoError;
  String? _promoSuccess;
  String _selectedPayment = 'mtn';

  final _promoCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _loadCart(); }

  @override
  void dispose() { _promoCtrl.dispose(); super.dispose(); }

  Future<void> _loadCart() async {
    try {
      final data = await ref.read(zovaApiProvider).getCart();
      if (mounted) setState(() { _cart = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _cart = {'items': [], 'total': '0'}; _loading = false; });
    }
  }

  List<dynamic> get _items => (_cart?['items'] as List?) ?? [];
  double get _total => double.tryParse(_cart?['total']?.toString() ?? '0') ?? 0;
  double get _discount => double.tryParse(_cart?['discount']?.toString() ?? '0') ?? 0;
  double get _finalTotal => _total - _discount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: Column(children: [
        // Header
        Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 8, left: 16, right: 16, bottom: 16),
          decoration: const BoxDecoration(color: const Color(0xFF0E0E18), border: Border(bottom: BorderSide(color: const Color(0xFF1e1e2e)))),
          child: Row(children: [
            GestureDetector(
              onTap: () => context.pop(),
              child: Container(width: 40, height: 40,
                decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18)),
            ),
            const SizedBox(width: 16),
            const Text('Mon panier', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
            const Spacer(),
            if (_items.isNotEmpty) Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
              child: Text('${_items.length}', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),

        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2))
          : _items.isEmpty
            ? _EmptyCart()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                  // Articles
                  ...List.generate(_items.length, (i) {
                    final item    = _items[i] as Map<String,dynamic>;
                    final product = item['product'] as Map<String,dynamic>? ?? {};
                    final title   = product['title'] as String? ?? item['product_snapshot'] as String? ?? 'Produit';
                    final price   = double.tryParse(item['unit_price']?.toString() ?? '0') ?? 0;
                    final qty     = int.tryParse(item['qty']?.toString() ?? '1') ?? 1;

                    return Dismissible(
                      key: Key(item['product_id'] as String? ?? '$i'),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => _removeItem(item['product_id'] as String? ?? ''),
                      background: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(color: ZovaColors.error.withOpacity(0.15), borderRadius: BorderRadius.circular(16)),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete_outline_rounded, color: ZovaColors.error, size: 28),
                      ),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
                        child: Row(children: [
                          // Image produit
                          Container(
                            width: 72, height: 72,
                            decoration: BoxDecoration(
                              gradient: ZovaColors.gradientPrimary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 32))),
                          ),
                          const SizedBox(width: 14),
                          // Infos
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600, height: 1.3)),
                            const SizedBox(height: 6),
                            ShaderMask(
                              shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                              child: Text('\$${price.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                            ),
                          ])),
                          // Contrôle quantité
                          Column(children: [
                            Container(
                              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF1e1e2e))),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                GestureDetector(
                                  onTap: () => qty > 1 ? _updateQty(item, qty - 1) : null,
                                  child: Container(width: 32, height: 32,
                                    child: Icon(Icons.remove_rounded, size: 16, color: qty > 1 ? Colors.white : ZovaColors.text3Dark)),
                                ),
                                Container(
                                  width: 32, height: 32,
                                  alignment: Alignment.center,
                                  child: Text('$qty', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                                ),
                                GestureDetector(
                                  onTap: () => _updateQty(item, qty + 1),
                                  child: const SizedBox(width: 32, height: 32,
                                    child: Icon(Icons.add_rounded, size: 16, color: Colors.white)),
                                ),
                              ]),
                            ),
                            const SizedBox(height: 6),
                            Text('\$${(price * qty).toStringAsFixed(2)}',
                              style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
                          ]),
                        ]),
                      ),
                    );
                  }),

                  // Glisser pour supprimer
                  Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.swipe_left_rounded, size: 14, color: ZovaColors.text3Dark),
                    const SizedBox(width: 4),
                    Text('Glisser pour supprimer', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
                  ])),

                  const SizedBox(height: 24),

                  // Code promo
                  const Text('Code promo', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: TextField(
                      controller: _promoCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        hintText: 'ZOVA10, SUMMER25...',
                        hintStyle: TextStyle(color: ZovaColors.text3Dark),
                        filled: true, fillColor: const Color(0xFF131320),
                        prefixIcon: const Icon(Icons.local_offer_outlined, color: ZovaColors.primary, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      ),
                    )),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _applyPromo,
                      child: Container(
                        height: 50, padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12)),
                        child: const Center(child: Text('Appliquer', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
                      ),
                    ),
                  ]),
                  if (_promoError != null) ...[
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.error_outline, color: ZovaColors.error, size: 14),
                      const SizedBox(width: 6),
                      Text(_promoError!, style: const TextStyle(color: ZovaColors.error, fontSize: 12)),
                    ]),
                  ],
                  if (_promoSuccess != null) ...[
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.check_circle_outline, color: ZovaColors.success, size: 14),
                      const SizedBox(width: 6),
                      Text(_promoSuccess!, style: const TextStyle(color: ZovaColors.success, fontSize: 12)),
                    ]),
                  ],

                  const SizedBox(height: 24),

                  // Méthode de paiement
                  const Text('Méthode de paiement', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  _PaymentMethods(selected: _selectedPayment, onSelect: (v) => setState(() => _selectedPayment = v)),

                  const SizedBox(height: 24),

                  // Récapitulatif
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
                    child: Column(children: [
                      _SummaryRow('Sous-total', '\$${_total.toStringAsFixed(2)}'),
                      if (_discount > 0) ...[
                        const SizedBox(height: 8),
                        _SummaryRow('Réduction', '-\$${_discount.toStringAsFixed(2)}', color: ZovaColors.success),
                      ],
                      const SizedBox(height: 8),
                      _SummaryRow('Livraison', 'Gratuite', color: ZovaColors.success),
                      const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(color: const Color(0xFF1e1e2e))),
                      Row(children: [
                        const Text('Total', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                        const Spacer(),
                        ShaderMask(
                          shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                          child: Text('\$${_finalTotal.toStringAsFixed(2)}',
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
                        ),
                      ]),
                    ]),
                  ),

                  const SizedBox(height: 100),
                ]),
              ),
        ),

        // Bouton commander
        if (!_loading && _items.isNotEmpty)
          Container(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).padding.bottom + 16),
            decoration: const BoxDecoration(color: const Color(0xFF0E0E18), border: Border(top: BorderSide(color: const Color(0xFF1e1e2e)))),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Text('Total : ', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
                ShaderMask(
                  shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                  child: Text('\$${_finalTotal.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
                ),
                const Spacer(),
                Text('${_items.length} article${_items.length > 1 ? 's' : ''}',
                  style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
              ]),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _checkingOut ? null : _checkout,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity, height: 54,
                  decoration: BoxDecoration(
                    gradient: _checkingOut ? null : ZovaColors.gradientPrimary,
                    color: _checkingOut ? const Color(0xFF131320) : null,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: _checkingOut ? [] : [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
                  ),
                  child: Center(child: _checkingOut
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(_paymentIcon, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 8),
                        const Text('Commander maintenant', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                      ]),
                  ),
                ),
              ),
            ]),
          ),
      ]),
    );
  }

  String get _paymentIcon {
    switch (_selectedPayment) {
      case 'mtn':    return '📱';
      case 'orange': return '🟠';
      case 'wave':   return '💙';
      case 'card':   return '💳';
      default:       return '💰';
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: ZovaColors.error,
    ));
  }

  Future<void> _removeItem(String productId) async {
    try {
      await ref.read(zovaApiProvider).removeFromCart(productId);
      await _loadCart();
    } catch (_) {
      _showError('Impossible de retirer cet article. Réessaie.');
      _loadCart();
    }
  }

  Future<void> _updateQty(Map<String,dynamic> item, int newQty) async {
    try {
      await ref.read(zovaApiProvider).updateCartItem(
        item['product_id'] as String,
        newQty,
      );
      await _loadCart();
    } catch (_) {
      _showError('Impossible de modifier la quantité. Réessaie.');
    }
  }

  Future<void> _applyPromo() async {
    final code = _promoCtrl.text.trim().toUpperCase();
    if (code.isEmpty) return;
    setState(() { _promoError = null; _promoSuccess = null; });
    try {
      final result = await ref.read(zovaApiProvider).applyPromoCode(code);
      setState(() => _promoSuccess = '✅ ${result['description']} appliqué — \$${result['discount']} de réduction !');
      await _loadCart();
    } catch (e) {
      setState(() => _promoError = e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _checkout() async {
  if (!mounted) return;
  context.push('/checkout');
}

  void _showOrderSuccess() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OrderSuccessSheet(
        total: _finalTotal,
        payment: _selectedPayment,
        onDone: () { Navigator.pop(context); context.go('/feed'); },
      ),
    );
  }
}

// ── Méthodes de paiement ──────────────────────────────────────
class _PaymentMethods extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;
  const _PaymentMethods({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final methods = [
      {'id': 'mtn',    'label': 'MTN Mobile Money', 'emoji': '📱', 'color': const Color(0xFFFFCC00)},
      {'id': 'orange', 'label': 'Orange Money',      'emoji': '🟠', 'color': const Color(0xFFFF6600)},
      {'id': 'wave',   'label': 'Wave',              'emoji': '💙', 'color': const Color(0xFF1E90FF)},
      {'id': 'card',   'label': 'Carte bancaire',    'emoji': '💳', 'color': ZovaColors.primary},
    ];

    return Column(children: methods.map((m) {
      final isSelected = selected == m['id'];
      return GestureDetector(
        onTap: () => onSelect(m['id'] as String),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isSelected ? (m['color'] as Color).withOpacity(0.1) : const Color(0xFF0E0E18),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isSelected ? (m['color'] as Color) : const Color(0xFF1e1e2e), width: isSelected ? 1.5 : 1),
          ),
          child: Row(children: [
            Container(width: 44, height: 44,
              decoration: BoxDecoration(color: (m['color'] as Color).withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
              child: Center(child: Text(m['emoji'] as String, style: const TextStyle(fontSize: 22)))),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m['label'] as String, style: TextStyle(color: isSelected ? Colors.white : ZovaColors.text2Dark, fontSize: 14, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400)),
              Text(isSelected ? 'Sélectionné' : 'Appuyer pour sélectionner',
                style: TextStyle(color: isSelected ? (m['color'] as Color) : ZovaColors.text3Dark, fontSize: 11)),
            ]),
            const Spacer(),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22, height: 22,
              decoration: BoxDecoration(
                gradient: isSelected ? ZovaColors.gradientPrimary : null,
                color: isSelected ? null : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? Colors.transparent : const Color(0xFF1e1e2e), width: 1.5),
              ),
              child: isSelected ? const Icon(Icons.check_rounded, color: Colors.white, size: 14) : null,
            ),
          ]),
        ),
      );
    }).toList());
  }
}

// ── Ligne récapitulatif ───────────────────────────────────────
class _SummaryRow extends StatelessWidget {
  final String label, value;
  final Color? color;
  const _SummaryRow(this.label, this.value, {this.color});
  @override
  Widget build(BuildContext context) => Row(children: [
    Text(label, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
    const Spacer(),
    Text(value, style: TextStyle(color: color ?? Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
  ]);
}

// ── Panier vide ───────────────────────────────────────────────
class _EmptyCart extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Container(width: 100, height: 100,
      decoration: BoxDecoration(color: const Color(0xFF131320), shape: BoxShape.circle, border: Border.all(color: const Color(0xFF1e1e2e))),
      child: const Center(child: Text('🛒', style: TextStyle(fontSize: 48)))),
    const SizedBox(height: 20),
    const Text('Panier vide', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
    const SizedBox(height: 8),
    Text('Découvre des produits incroyables', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
    const SizedBox(height: 32),
    GestureDetector(
      onTap: () => context.go('/explore'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(14)),
        child: const Text('Explorer les produits', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
      ),
    ),
  ]));
}

// ── Confirmation commande ─────────────────────────────────────
class _OrderSuccessSheet extends StatefulWidget {
  final double total;
  final String payment;
  final VoidCallback onDone;
  const _OrderSuccessSheet({required this.total, required this.payment, required this.onDone});
  @override State<_OrderSuccessSheet> createState() => _OrderSuccessSheetState();
}

class _OrderSuccessSheetState extends State<_OrderSuccessSheet> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale, _fade;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _scale = Tween<double>(begin: 0.5, end: 1).animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fade  = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  String get _paymentLabel {
    switch (widget.payment) {
      case 'mtn':    return 'MTN Mobile Money';
      case 'orange': return 'Orange Money';
      case 'wave':   return 'Wave';
      case 'card':   return 'Carte bancaire';
      default:       return 'Paiement';
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).padding.bottom + 24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
      const SizedBox(height: 32),
      ScaleTransition(scale: _scale, child: FadeTransition(opacity: _fade,
        child: Container(
          width: 90, height: 90,
          decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.15), shape: BoxShape.circle, border: Border.all(color: ZovaColors.success.withOpacity(0.4), width: 2)),
          child: const Center(child: Text('✅', style: TextStyle(fontSize: 44))),
        ),
      )),
      const SizedBox(height: 20),
      FadeTransition(opacity: _fade, child: Column(children: [
        const Text('Commande confirmée !', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
        const SizedBox(height: 8),
        Text('Paiement de \$${widget.total.toStringAsFixed(2)} via $_paymentLabel',
          style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        Container(padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
          child: Column(children: [
            _InfoRow(Icons.confirmation_number_outlined, 'Numéro de commande', 'ZV-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}'),
            const SizedBox(height: 10),
            _InfoRow(Icons.local_shipping_outlined, 'Livraison estimée', '3-5 jours ouvrables'),
            const SizedBox(height: 10),
            _InfoRow(Icons.notifications_outlined, 'Suivi', 'Notification SMS + Email'),
          ]),
        ),
        const SizedBox(height: 28),
        GestureDetector(
          onTap: widget.onDone,
          child: Container(
            width: double.infinity, height: 54,
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(14)),
            child: const Center(child: Text('Retour au feed', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600))),
          ),
        ),
      ])),
    ]),
  );
}


class _InfoRow extends StatelessWidget {
  final IconData icon; final String label, value;
  const _InfoRow(this.icon, this.label, this.value);
  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, color: ZovaColors.primary, size: 18),
    const SizedBox(width: 10),
    Text(label, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
    const Spacer(),
    Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
  ]);
}
