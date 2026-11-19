// ============================================================
// ZOVA — lib/features/commerce/presentation/screens/checkout_screen.dart
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/cart_provider.dart';
import '../../../../core/providers/order_provider.dart';
import '../../../../models/cart.dart';
import '../../../../models/order.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  // Champs adresse
  final _nameCtrl    = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl    = TextEditingController();
  final _noteCtrl    = TextEditingController();

  // Méthode livraison
  String _deliveryMethod = 'standard';
  bool   _submitting     = false;
  String? _error;

  // Options de livraison réelles
  final _deliveryOptions = [
    {
      'value'      : 'standard',
      'label'      : 'Livraison standard',
      'delay'      : '5-7 jours ouvrables',
      'price'      : 0.0,
      'price_label': 'Gratuit',
      'icon'       : '📦',
    },
    {
      'value'      : 'express',
      'label'      : 'Livraison express',
      'delay'      : '2-3 jours ouvrables',
      'price'      : 5.99,
      'price_label': '\$5.99',
      'icon'       : '⚡',
    },
    {
      'value'      : 'overnight',
      'label'      : 'Livraison J+1',
      'delay'      : 'Lendemain avant 12h',
      'price'      : 12.99,
      'price_label': '\$12.99',
      'icon'       : '🚀',
    },
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  double get _deliveryPrice {
    final option = _deliveryOptions.firstWhere((o) => o['value'] == _deliveryMethod);
    return option['price'] as double;
  }

  Future<void> _placeOrder(Cart cart) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _submitting = true; _error = null; });

    try {
      final shippingAddress = ShippingAddress(
        name   : _nameCtrl.text.trim(),
        phone  : _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        city   : _cityCtrl.text.trim(),
      );

      final order = await ref.read(ordersProvider.notifier).createOrder(
        shippingAddress: shippingAddress,
        note: _noteCtrl.text.trim().isNotEmpty ? _noteCtrl.text.trim() : null,
      );

      if (!mounted) return;

      // Invalider le panier
      ref.invalidate(cartProvider);

      // Aller au paiement
      context.push('/payment', extra: order);

    } catch (e) {
      if (mounted) setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartAsync = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF06060E),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Finaliser la commande',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Retour',
        ),
      ),
      body: cartAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: ZovaColors.primary)),
        error: (e, _) => Center(child: Text('$e', style: const TextStyle(color: Colors.white))),
        data: (cart) {
          if (cart.isEmpty) {
            return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('🛒', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 16),
              const Text('Panier vide', style: TextStyle(color: Colors.white, fontSize: 18)),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12)),
                  child: const Text('Retour', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ]));
          }

          final deliveryPrice = _deliveryPrice;
          final total = cart.total + deliveryPrice;

          return Form(
            key: _formKey,
            child: Column(children: [
              // ── Barre de progression ──
              _StepIndicator(currentStep: 2),

              Expanded(child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                  // ── Résumé panier ──
                  _SectionTitle('Résumé de la commande'),
                  const SizedBox(height: 12),
                  _CartSummaryCard(cart: cart),

                  const SizedBox(height: 24),

                  // ── Adresse de livraison ──
                  _SectionTitle('Adresse de livraison'),
                  const SizedBox(height: 12),

                  _ZovaField(
                    controller: _nameCtrl,
                    label: 'Nom complet',
                    hint: 'Jean Dupont',
                    icon: Icons.person_outline_rounded,
                    validator: (v) => v!.trim().isEmpty ? 'Nom requis' : null,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  _ZovaField(
                    controller: _phoneCtrl,
                    label: 'Numéro de téléphone',
                    hint: '+229 97 00 00 00',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (v) {
                      if (v!.trim().isEmpty) return 'Téléphone requis';
                      if (v.trim().length < 8) return 'Numéro invalide';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _ZovaField(
                    controller: _addressCtrl,
                    label: 'Adresse complète',
                    hint: 'Rue, quartier, numéro...',
                    icon: Icons.location_on_outlined,
                    maxLines: 2,
                    validator: (v) => v!.trim().isEmpty ? 'Adresse requise' : null,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const SizedBox(height: 12),
                  _ZovaField(
                    controller: _cityCtrl,
                    label: 'Ville / Pays',
                    hint: 'Cotonou, Bénin',
                    icon: Icons.location_city_outlined,
                    validator: (v) => v!.trim().isEmpty ? 'Ville requise' : null,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  _ZovaField(
                    controller: _noteCtrl,
                    label: 'Note pour le livreur (optionnel)',
                    hint: 'Instructions spéciales...',
                    icon: Icons.notes_rounded,
                    maxLines: 2,
                    required: false,
                  ),

                  const SizedBox(height: 24),

                  // ── Méthode de livraison ──
                  _SectionTitle('Méthode de livraison'),
                  const SizedBox(height: 12),
                  ..._deliveryOptions.map((option) => _DeliveryOption(
                    option: option,
                    selected: _deliveryMethod == option['value'],
                    onTap: () => setState(() => _deliveryMethod = option['value'] as String),
                  )),

                  const SizedBox(height: 24),

                  // ── Récapitulatif prix ──
                  _SectionTitle('Récapitulatif'),
                  const SizedBox(height: 12),
                  _PriceSummary(
                    subtotal      : cart.total,
                    deliveryPrice : deliveryPrice,
                    total         : total,
                  ),

                  // ── Erreur ──
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ZovaColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ZovaColors.error.withOpacity(0.3)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.error_outline_rounded, color: ZovaColors.error, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13))),
                      ]),
                    ),
                  ],

                  const SizedBox(height: 100),
                ]),
              )),

              // ── Bouton commander ──
              Container(
                padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).padding.bottom + 20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E0E18),
                  border: const Border(top: BorderSide(color: const Color(0xFF1e1e2e))),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, -4))],
                ),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Total à payer', style: GoogleFonts.dmSans(color: ZovaColors.text2Dark, fontSize: 14)),
                    ShaderMask(
                      shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                      child: Text(
                        '\$${total.toStringAsFixed(2)}',
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: _submitting ? null : () => _placeOrder(cart),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: double.infinity, height: 56,
                      decoration: BoxDecoration(
                        gradient: _submitting ? null : ZovaColors.gradientPrimary,
                        color: _submitting ? const Color(0xFF1e1e2e) : null,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: _submitting ? null : [
                          BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8)),
                        ],
                      ),
                      child: Center(child: _submitting
                        ? const SizedBox(width: 24, height: 24,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(Icons.lock_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 8),
                            Text('Confirmer et payer', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                          ]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.verified_user_outlined, color: ZovaColors.success, size: 14),
                    const SizedBox(width: 5),
                    Text('Paiement 100% sécurisé · SSL', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
                  ]),
                ]),
              ),
            ]),
          );
        },
      ),
    );
  }
}

// ── Barre de progression ──────────────────────────────────────
class _StepIndicator extends StatelessWidget {
  final int currentStep;
  const _StepIndicator({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    final steps = ['Panier', 'Livraison', 'Paiement'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      color: const Color(0xFF0E0E18),
      child: Row(children: steps.asMap().entries.map((e) {
        final i       = e.key + 1;
        final label   = e.value;
        final done    = i < currentStep;
        final active  = i == currentStep;
        return Expanded(child: Row(children: [
          Column(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 32, height: 32,
              decoration: BoxDecoration(
                gradient: active || done ? ZovaColors.gradientPrimary : null,
                color: active || done ? null : const Color(0xFF1e1e2e),
                shape: BoxShape.circle,
              ),
              child: Center(child: done
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                : Text('$i', style: TextStyle(
                    color: active ? Colors.white : ZovaColors.text3Dark,
                    fontWeight: FontWeight.w700, fontSize: 13))),
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(
              color: active ? Colors.white : ZovaColors.text3Dark,
              fontSize: 11, fontWeight: active ? FontWeight.w600 : FontWeight.normal)),
          ]),
          if (i < steps.length) Expanded(child: Container(
            height: 2, margin: const EdgeInsets.only(bottom: 18),
            color: done ? ZovaColors.primary : const Color(0xFF1e1e2e),
          )),
        ]));
      }).toList()),
    );
  }
}

// ── Résumé panier ─────────────────────────────────────────────
class _CartSummaryCard extends StatelessWidget {
  final Cart cart;
  const _CartSummaryCard({required this.cart});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
      child: Column(children: [
        ...cart.items.take(3).map((item) => Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: item.imageUrl != null
                ? Image.network(item.imageUrl!, width: 44, height: 44, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _ItemEmoji())
                : _ItemEmoji(),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.productName, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              if (item.variantLabel.isNotEmpty)
                Text(item.variantLabel, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
            ])),
            Text('x${item.quantity}', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
            const SizedBox(width: 8),
            Text('\$${item.subtotal.toStringAsFixed(2)}',
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
          ]),
        )),
        if (cart.items.length > 3) Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: Text('+ ${cart.items.length - 3} autre(s) article(s)',
            style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
        ),
        const SizedBox(height: 12),
        const Divider(color: const Color(0xFF1e1e2e), height: 1),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('${cart.itemCount} article${cart.itemCount > 1 ? 's' : ''}',
              style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
            Text('\$${cart.total.toStringAsFixed(2)}',
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          ]),
        ),
      ]),
    );
  }
}

class _ItemEmoji extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 44, height: 44, color: const Color(0xFF131320),
    child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 20))),
  );
}

// ── Option livraison ──────────────────────────────────────────
class _DeliveryOption extends StatelessWidget {
  final Map<String,dynamic> option;
  final bool selected;
  final VoidCallback onTap;
  const _DeliveryOption({required this.option, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? ZovaColors.primary.withOpacity(0.08) : const Color(0xFF0E0E18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? ZovaColors.primary : const Color(0xFF1e1e2e),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(children: [
          Text(option['icon'] as String, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(option['label'] as String,
              style: TextStyle(color: selected ? Colors.white : ZovaColors.text2Dark,
                fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(option['delay'] as String,
              style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
          ])),
          Text(option['price_label'] as String,
            style: TextStyle(
              color: selected ? ZovaColors.primary : Colors.white,
              fontSize: 14, fontWeight: FontWeight.w700,
            )),
          const SizedBox(width: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 20, height: 20,
            decoration: BoxDecoration(
              gradient: selected ? ZovaColors.gradientPrimary : null,
              border: Border.all(color: selected ? Colors.transparent : const Color(0xFF1e1e2e), width: 2),
              shape: BoxShape.circle,
            ),
            child: selected ? const Icon(Icons.check_rounded, color: Colors.white, size: 12) : null,
          ),
        ]),
      ),
    );
  }
}

// ── Récap prix ────────────────────────────────────────────────
class _PriceSummary extends StatelessWidget {
  final double subtotal, deliveryPrice, total;
  const _PriceSummary({required this.subtotal, required this.deliveryPrice, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
      child: Column(children: [
        _PriceRow('Sous-total', '\$${subtotal.toStringAsFixed(2)}'),
        const SizedBox(height: 8),
        _PriceRow('Livraison', deliveryPrice == 0 ? 'Gratuit' : '\$${deliveryPrice.toStringAsFixed(2)}',
          valueColor: deliveryPrice == 0 ? ZovaColors.success : null),
        const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(color: const Color(0xFF1e1e2e))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Total', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          ShaderMask(
            shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
            child: Text('\$${total.toStringAsFixed(2)}',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
          ),
        ]),
      ]),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label, value;
  final Color? valueColor;
  const _PriceRow(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
      Text(value, style: TextStyle(color: valueColor ?? Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
    ],
  );
}

// ── Champ de formulaire ───────────────────────────────────────
class _ZovaField extends StatelessWidget {
  final TextEditingController controller;
  final String label, hint;
  final IconData icon;
  final TextInputType keyboardType;
  final int maxLines;
  final String? Function(String?)? validator;
  final bool required;
  final TextCapitalization textCapitalization;

  const _ZovaField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.validator,
    this.required = true,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
        if (!required) Text(' (optionnel)', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
      ]),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        textCapitalization: textCapitalization,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
          prefixIcon: Icon(icon, color: ZovaColors.text3Dark, size: 20),
          filled: true,
          fillColor: const Color(0xFF0E0E18),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.error)),
          focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.error, width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          errorStyle: const TextStyle(color: ZovaColors.error, fontSize: 11),
        ),
      ),
    ]);
  }
}

// ── Section title ─────────────────────────────────────────────
class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 4, height: 18, decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(2))),
    const SizedBox(width: 10),
    Text(text, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
  ]);
}