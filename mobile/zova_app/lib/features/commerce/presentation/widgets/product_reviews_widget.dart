import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class ProductReviewsWidget extends ConsumerStatefulWidget {
  final String productId;
  const ProductReviewsWidget({super.key, required this.productId});

  @override
  ConsumerState<ProductReviewsWidget> createState() => _ProductReviewsWidgetState();
}

class _ProductReviewsWidgetState extends ConsumerState<ProductReviewsWidget> {
  List<dynamic> _reviews = [];
  Map<String, dynamic>? _distribution;
  int _total = 0;
  bool _loading = true;
  bool _verifiedOnly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.getProductReviews(widget.productId, verifiedOnly: _verifiedOnly);
      if (mounted) setState(() {
        _reviews = (res['data'] as List?) ?? [];
        _distribution = res['distribution'] as Map<String, dynamic>?;
        _total = (res['meta']?['total'] as num?)?.toInt() ?? 0;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openReviewForm() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReviewFormSheet(productId: widget.productId),
    );
    if (result == true) _load();
  }

  double get _averageRating {
    if (_distribution == null) return 0;
    final five = int.tryParse(_distribution!['five']?.toString() ?? '0') ?? 0;
    final four = int.tryParse(_distribution!['four']?.toString() ?? '0') ?? 0;
    final three = int.tryParse(_distribution!['three']?.toString() ?? '0') ?? 0;
    final two = int.tryParse(_distribution!['two']?.toString() ?? '0') ?? 0;
    final one = int.tryParse(_distribution!['one']?.toString() ?? '0') ?? 0;
    final total = five + four + three + two + one;
    if (total == 0) return 0;
    return (five * 5 + four * 4 + three * 3 + two * 2 + one * 1) / total;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Text('Avis clients', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
        const Spacer(),
        TextButton(
          onPressed: _openReviewForm,
          child: const Text('Laisser un avis', style: TextStyle(color: ZovaColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
        ),
      ]),

      if (_total > 0) ...[
        const SizedBox(height: 8),
        Row(children: [
          Text(_averageRating.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: List.generate(5, (i) => Icon(
              i < _averageRating.round() ? Icons.star_rounded : Icons.star_border_rounded,
              color: ZovaColors.gold, size: 16,
            ))),
            const SizedBox(height: 2),
            Text('$_total avis', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
          ]),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          FilterChip(
            label: const Text('Achats vérifiés uniquement', style: TextStyle(fontSize: 11)),
            selected: _verifiedOnly,
            onSelected: (val) { setState(() => _verifiedOnly = val); _load(); },
            selectedColor: ZovaColors.primary.withOpacity(0.2),
            checkmarkColor: ZovaColors.primary,
            backgroundColor: const Color(0xFF131320),
            labelStyle: TextStyle(color: _verifiedOnly ? ZovaColors.primary : ZovaColors.text2Dark),
            side: BorderSide(color: _verifiedOnly ? ZovaColors.primary : const Color(0xFF1e1e2e)),
          ),
        ]),
      ],

      const SizedBox(height: 16),

      if (_reviews.isEmpty)
        Center(child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(children: [
            const Text('💬', style: TextStyle(fontSize: 40)),
            const SizedBox(height: 8),
            Text('Aucun avis pour le moment', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
          ]),
        ))
      else
        ..._reviews.map((r) => _ReviewCard(review: r as Map<String, dynamic>)),
    ]);
  }
}

class _ReviewCard extends StatelessWidget {
  final Map<String, dynamic> review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final rating = int.tryParse(review['rating']?.toString() ?? '0') ?? 0;
    final username = review['username']?.toString() ?? 'Utilisateur';
    final title = review['title']?.toString();
    final body = review['body']?.toString();
    final isVerified = review['is_verified_purchase'] == true;
    final sellerReply = review['seller_reply']?.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(radius: 14, backgroundColor: ZovaColors.primary.withOpacity(0.2),
            child: Text(username.isNotEmpty ? username[0].toUpperCase() : '?', style: const TextStyle(color: ZovaColors.primary, fontSize: 12, fontWeight: FontWeight.w700))),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(username, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              if (isVerified) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
                  child: Text('Achat vérifié', style: TextStyle(color: ZovaColors.success, fontSize: 9, fontWeight: FontWeight.w600)),
                ),
              ],
            ]),
            Row(children: List.generate(5, (i) => Icon(
              i < rating ? Icons.star_rounded : Icons.star_border_rounded,
              color: ZovaColors.gold, size: 12,
            ))),
          ])),
        ]),
        if (title != null && title.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
        if (body != null && body.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(body, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13, height: 1.4)),
        ],
        if (sellerReply != null && sellerReply.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: ZovaColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Réponse du vendeur', style: TextStyle(color: ZovaColors.primary, fontSize: 11, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(sellerReply, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _ReviewFormSheet extends ConsumerStatefulWidget {
  final String productId;
  const _ReviewFormSheet({required this.productId});

  @override
  ConsumerState<_ReviewFormSheet> createState() => _ReviewFormSheetState();
}

class _ReviewFormSheetState extends ConsumerState<_ReviewFormSheet> {
  int _rating = 0;
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    if (_rating == 0) { setState(() => _error = 'Choisis une note'); return; }
    setState(() { _saving = true; _error = null; });
    try {
      final api = ref.read(zovaApiProvider);
      await api.createReview(widget.productId, rating: _rating,
        title: _titleCtrl.text.trim().isEmpty ? null : _titleCtrl.text.trim(),
        body: _bodyCtrl.text.trim().isEmpty ? null : _bodyCtrl.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() {
        _error = 'Impossible d\'envoyer ton avis. Tu as peut-être déjà laissé un avis sur ce produit.';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: ZovaColors.bg2, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 40, height: 4, decoration: BoxDecoration(color: ZovaColors.bg4, borderRadius: BorderRadius.circular(2))),
      const SizedBox(height: 20),
      const Text('Laisser un avis', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) => GestureDetector(
        onTap: () => setState(() => _rating = i + 1),
        child: Padding(padding: const EdgeInsets.all(4), child: Icon(
          i < _rating ? Icons.star_rounded : Icons.star_border_rounded,
          color: ZovaColors.gold, size: 32,
        )),
      ))),
      const SizedBox(height: 16),
      TextField(controller: _titleCtrl, style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(hintText: 'Titre (optionnel)', hintStyle: TextStyle(color: ZovaColors.text3Dark),
          filled: true, fillColor: ZovaColors.bg3, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
      const SizedBox(height: 10),
      TextField(controller: _bodyCtrl, maxLines: 4, style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(hintText: 'Ton avis (optionnel)', hintStyle: TextStyle(color: ZovaColors.text3Dark),
          filled: true, fillColor: ZovaColors.bg3, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
      if (_error != null) ...[
        const SizedBox(height: 10),
        Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 12)),
      ],
      const SizedBox(height: 16),
      GestureDetector(
        onTap: _saving ? null : _submit,
        child: Container(width: double.infinity, height: 48,
          decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(14)),
          child: Center(child: _saving
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Text('Envoyer mon avis', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)))),
      ),
    ]),
  );
}
