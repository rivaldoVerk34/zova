import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/utils/currency_formatter.dart';

class CharityDetailScreen extends ConsumerStatefulWidget {
  final String charityId;
  const CharityDetailScreen({super.key, required this.charityId});
  @override ConsumerState<CharityDetailScreen> createState() => _CharityDetailScreenState();
}

class _CharityDetailScreenState extends ConsumerState<CharityDetailScreen> {
  Map<String,dynamic>? _charity;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final data = await ref.read(zovaApiProvider).getCharityDetail(widget.charityId);
      if (mounted) setState(() { _charity = data; _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(backgroundColor: Color(0xFF06060E), body: Center(child: CircularProgressIndicator(color: Color(0xFFFF6B6B), strokeWidth: 2)));
    if (_charity == null) return const Scaffold(backgroundColor: Color(0xFF06060E), body: Center(child: Text('Introuvable', style: TextStyle(color: Colors.white))));

    final name     = _charity!['name']         as String? ?? '';
    final desc     = _charity!['description']  as String? ?? '';
    final cover    = _charity!['cover_url']    as String?;
    final verified = _charity!['is_verified']  as bool?   ?? false;
    final raised   = double.tryParse(_charity!['total_raised']?.toString() ?? '0') ?? 0;
    final goal     = double.tryParse(_charity!['goal_amount']?.toString()  ?? '1') ?? 1;
    final donors   = int.tryParse(_charity!['donor_count']?.toString()     ?? '0') ?? 0;
    final progress = (raised / goal).clamp(0.0, 1.0);
    final updates  = (_charity!['updates']    as List?) ?? [];
    final topDonors= (_charity!['top_donors'] as List?) ?? [];

    String _fmt(double n) {
      if (n >= 1000000) return '${(n/1000000).toStringAsFixed(1)}M';
      if (n >= 1000) return '${(n/1000).toStringAsFixed(0)}K';
      return n.toStringAsFixed(0);
    }

    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: Stack(children: [
        CustomScrollView(slivers: [
          // Cover
          SliverAppBar(
            expandedHeight: 280, pinned: true,
            backgroundColor: const Color(0xFF06060E),
            leading: GestureDetector(onTap: () => Navigator.pop(context),
              child: Container(margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18))),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(fit: StackFit.expand, children: [
                cover != null
                  ? Image.network(cover, fit: BoxFit.cover, errorBuilder: (_,__,___) => Container(color: const Color(0xFF131320)))
                  : Container(color: const Color(0xFF131320)),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
                  colors: [Colors.transparent, Color(0xEE06060E)], begin: Alignment.topCenter, end: Alignment.bottomCenter))),
                if (verified) Positioned(top: 16, right: 16, child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20), border: Border.all(color: ZovaColors.success.withOpacity(0.5))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.verified_rounded, color: ZovaColors.success, size: 14),
                    const SizedBox(width: 5),
                    const Text('Association vérifiée', style: TextStyle(color: ZovaColors.success, fontSize: 11, fontWeight: FontWeight.w700)),
                  ]),
                )),
              ]),
            ),
          ),

          SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
            const SizedBox(height: 12),

            // Progress
            Container(padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Collecté', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                    Text(CurrencyFormatter.format(raised, currencyCode: (_charity?['currency_code'] ?? 'XOF').toString()), style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
                  ]),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    const Text('Objectif', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                    Text(CurrencyFormatter.format(goal, currencyCode: (_charity?['currency_code'] ?? 'XOF').toString()), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                  ]),
                ]),
                const SizedBox(height: 12),
                ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(
                  value: progress, minHeight: 10,
                  backgroundColor: const Color(0xFF1e1e2e),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFFFF6B6B)),
                )),
                const SizedBox(height: 8),
                Row(children: [
                  Text('${(progress * 100).toStringAsFixed(0)}% atteint', style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 12, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  const Icon(Icons.people_rounded, color: ZovaColors.text3Dark, size: 14),
                  const SizedBox(width: 4),
                  Text('$donors donateurs', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                ]),
              ]),
            ),

            const SizedBox(height: 16),

            // Description
            const Text('À propos', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(desc, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14, height: 1.6)),

            // Mises à jour
            if (updates.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('Preuves d\'utilisation', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              ...updates.map((u) {
                final up = u as Map;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.check_circle_rounded, color: ZovaColors.success, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(up['title'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700))),
                    ]),
                    if (up['amount_used'] != null && double.tryParse(up['amount_used'].toString())! > 0) ...[
                      const SizedBox(height: 4),
                      Text('${CurrencyFormatter.format(double.tryParse(up['amount_used'].toString()) ?? 0, currencyCode: (_charity?['currency_code'] ?? 'XOF').toString())} utilisés', style: const TextStyle(color: ZovaColors.success, fontSize: 11)),
                    ],
                  ]),
                );
              }),
            ],

            // Top donateurs
            if (topDonors.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('Top donateurs', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              ...topDonors.take(5).map((d) {
                final donor = d as Map;
                final isAnon = donor['is_anonymous'] as bool? ?? false;
                final username = isAnon ? 'Donateur anonyme' : '@${donor['username'] ?? 'anonyme'}';
                final amt = double.tryParse(donor['amount']?.toString() ?? '0') ?? 0;
                return Padding(padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Container(width: 36, height: 36, decoration: BoxDecoration(color: const Color(0xFF131320), shape: BoxShape.circle),
                      child: Center(child: Text(isAnon ? '🎭' : username[1].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 14)))),
                    const SizedBox(width: 10),
                    Expanded(child: Text(username, style: const TextStyle(color: Colors.white, fontSize: 13))),
                    Text(CurrencyFormatter.format(amt, currencyCode: (_charity?['currency_code'] ?? 'XOF').toString()), style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 13, fontWeight: FontWeight.w700)),
                  ]));
              }),
            ],

            const SizedBox(height: 100),
          ]))),
        ]),

        // Bouton don fixe
        Positioned(bottom: 0, left: 0, right: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 16),
            color: const Color(0xFF06060E),
            child: GestureDetector(
              onTap: () => _showDonationSheet(context),
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFF0050)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: const Color(0xFFFF0050).withOpacity(0.4), blurRadius: 20, offset: const Offset(0,6))],
                ),
                child: const Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('💝', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 10),
                  Text('Faire un don maintenant', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                ])),
              ),
            ),
          )),
      ]),
    );
  }

  void _showDonationSheet(BuildContext context) {
    final amounts = [500, 1000, 2000, 5000, 10000, 25000];
    double selected = 1000;
    String method = 'mtn';
    String? message;
    bool anonymous = false;
    bool donating = false;

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Container(
        decoration: const BoxDecoration(color: Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
          const Text('Faire un don 💝', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
          const SizedBox(height: 20),

          // Montants prédéfinis
          const Align(alignment: Alignment.centerLeft, child: Text('Montant (FCFA)', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: amounts.map((a) => GestureDetector(
            onTap: () => setS(() => selected = a.toDouble()),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                gradient: selected == a ? const LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFF0050)]) : null,
                color: selected == a ? null : const Color(0xFF131320),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: selected == a ? Colors.transparent : const Color(0xFF1e1e2e)),
              ),
              child: Text('${a >= 1000 ? '${a~/1000}K' : a} F', style: TextStyle(color: selected == a ? Colors.white : ZovaColors.text2Dark, fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          )).toList()),

          const SizedBox(height: 16),

          // Méthode paiement
          const Align(alignment: Alignment.centerLeft, child: Text('Via Mobile Money', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
          const SizedBox(height: 10),
          Row(children: [
            _MMBtn('mtn', '📱 MTN', method, (v) => setS(() => method = v)),
            const SizedBox(width: 8),
            _MMBtn('orange', '🟠 Orange', method, (v) => setS(() => method = v)),
            const SizedBox(width: 8),
            _MMBtn('wave', '💙 Wave', method, (v) => setS(() => method = v)),
          ]),

          const SizedBox(height: 16),

          // Message optionnel
          const Align(alignment: Alignment.centerLeft, child: Text('Message (optionnel)', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
          const SizedBox(height: 10),
          TextField(
            maxLines: 2,
            maxLength: 200,
            style: const TextStyle(color: Colors.white),
            onChanged: (v) => message = v,
            decoration: InputDecoration(
              hintText: 'Un mot d\'encouragement...',
              hintStyle: TextStyle(color: ZovaColors.text3Dark),
              filled: true, fillColor: const Color(0xFF131320),
              counterStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 11),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFFF6B6B), width: 1.5)),
            ),
          ),

          const SizedBox(height: 16),

          // Anonyme
          Row(children: [
            Switch(value: anonymous, onChanged: (v) => setS(() => anonymous = v), activeColor: const Color(0xFFFF6B6B)),
            const SizedBox(width: 8),
            const Text('Don anonyme', style: TextStyle(color: Colors.white, fontSize: 13)),
          ]),

          const SizedBox(height: 16),

          // Bouton confirmer
          GestureDetector(
            onTap: donating ? null : () async {
              setS(() => donating = true);
              try {
                await ref.read(zovaApiProvider).donate(
                  widget.charityId,
                  amount: selected,
                  paymentMethod: method,
                  message: (message != null && message!.trim().isNotEmpty) ? message!.trim() : null,
                  isAnonymous: anonymous,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('💝 Don de ${CurrencyFormatter.format(selected, currencyCode: (_charity?['currency_code'] ?? 'XOF').toString())} effectué ! Merci !'),
                    backgroundColor: const Color(0xFFFF6B6B),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ));
                  _load();
                }
              } catch (e) {
                if (ctx.mounted) {
                  setS(() => donating = false);
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                    content: Text('❌ ${e.toString().replaceAll('Exception: ', '')}'),
                    backgroundColor: ZovaColors.error,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ));
                }
              }
            },
            child: Container(
              width: double.infinity, height: 54,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFF0050)]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: const Color(0xFFFF0050).withOpacity(0.3), blurRadius: 16, offset: const Offset(0,6))],
              ),
              child: Center(child: donating
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text('Confirmer ${CurrencyFormatter.format(selected, currencyCode: (_charity?['currency_code'] ?? 'XOF').toString())} via ${method.toUpperCase()}',
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700))),
            ),
          ),
        ]),
      ))),
    );
  }
}

Widget _MMBtn(String id, String label, String selected, ValueChanged<String> onTap) {
  final active = selected == id;
  return Expanded(child: GestureDetector(
    onTap: () => onTap(id),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: 42,
      decoration: BoxDecoration(
        gradient: active ? const LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFF0050)]) : null,
        color: active ? null : const Color(0xFF131320),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: active ? Colors.transparent : const Color(0xFF1e1e2e)),
      ),
      child: Center(child: Text(label, style: TextStyle(color: active ? Colors.white : ZovaColors.text2Dark, fontSize: 11, fontWeight: FontWeight.w600))),
    ),
  ));
}
