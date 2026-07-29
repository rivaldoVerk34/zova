import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

final _charitiesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  return ref.read(zovaApiProvider).getCharities();
});

class CharitiesScreen extends ConsumerStatefulWidget {
  const CharitiesScreen({super.key});
  @override ConsumerState<CharitiesScreen> createState() => _CharitiesScreenState();
}

class _CharitiesScreenState extends ConsumerState<CharitiesScreen> {
  String _filter = 'all';
  final _cats = [
    {'id':'all','label':'Toutes','emoji':'💝'},
    {'id':'orphanage','label':'Orphelinats','emoji':'🏠'},
    {'id':'education','label':'Éducation','emoji':'📚'},
    {'id':'health','label':'Santé','emoji':'🏥'},
    {'id':'environment','label':'Environnement','emoji':'🌿'},
  ];

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_charitiesProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(child: Column(children: [
        // Header
        Padding(padding: const EdgeInsets.fromLTRB(16,12,16,16), child: Row(children: [
          GestureDetector(onTap: () => Navigator.pop(context),
            child: Container(width:40,height:40,
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18))),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ShaderMask(shaderCallback: (b) => const LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFF0050)]).createShader(b),
              child: const Text('Faire un don 💝', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
            Text('Associations vérifiées · Mobile Money 1-tap', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
          ]),
        ])),

        // Filtres
        SizedBox(height: 38, child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: _cats.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final cat = _cats[i];
            final active = _filter == cat['id'];
            return GestureDetector(
              onTap: () => setState(() => _filter = cat['id'] as String),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: active ? const LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFF0050)]) : null,
                  color: active ? null : const Color(0xFF131320),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: active ? Colors.transparent : const Color(0xFF1e1e2e)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(cat['emoji'] as String, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 5),
                  Text(cat['label'] as String, style: TextStyle(color: active ? Colors.white : ZovaColors.text2Dark, fontSize: 12, fontWeight: active ? FontWeight.w700 : FontWeight.w400)),
                ]),
              ),
            );
          },
        )),
        const SizedBox(height: 12),

        // Liste
        Expanded(child: async.when(
          loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFFFF6B6B), strokeWidth: 2)),
          error: (_, __) => const Center(child: Text('Erreur', style: TextStyle(color: Colors.white))),
          data: (charities) {
            final filtered = _filter == 'all' ? charities : charities.where((c) => (c as Map)['category'] == _filter).toList();
            if (filtered.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('💝', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 16),
              const Text('Aucune association', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
            ]));
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: filtered.length,
              itemBuilder: (_, i) => _CharityCard(charity: filtered[i] as Map<String,dynamic>,
                onTap: () => context.push('/charity/${filtered[i]['id']}'),
              ),
            );
          },
        )),
      ])),
    );
  }
}

class _CharityCard extends StatefulWidget {
  final Map<String,dynamic> charity;
  final VoidCallback onTap;
  const _CharityCard({required this.charity, required this.onTap});

  @override
  State<_CharityCard> createState() => _CharityCardState();
}

class _CharityCardState extends State<_CharityCard> {
  Map<String,dynamic> get charity => widget.charity;
  VoidCallback get onTap => widget.onTap;

  @override
  Widget build(BuildContext context) {
    final name     = charity['name']         as String? ?? '';
    final desc     = charity['description']  as String? ?? '';
    final img      = charity['image_url']    as String?;
    final verified = charity['is_verified']  as bool?   ?? false;
    final raised   = double.tryParse(charity['total_raised']?.toString() ?? '0') ?? 0;
    final goal     = double.tryParse(charity['goal_amount']?.toString()  ?? '1') ?? 1;
    final donors   = int.tryParse(charity['donor_count']?.toString()     ?? '0') ?? 0;
    final cat      = charity['category']     as String? ?? '';
    final progress = (raised / goal).clamp(0.0, 1.0);

    final catEmoji = {'orphanage':'🏠','education':'📚','health':'🏥','environment':'🌿','poverty':'🤝','disaster':'🆘'}[cat] ?? '💝';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF1e1e2e))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Image cover
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Stack(children: [
              SizedBox(height: 160, width: double.infinity,
                child: img != null
                  ? Image.network(img, fit: BoxFit.cover, errorBuilder: (_,__,___) => Container(color: const Color(0xFF131320), child: Center(child: Text(catEmoji, style: const TextStyle(fontSize: 48)))))
                  : Container(color: const Color(0xFF131320), child: Center(child: Text(catEmoji, style: const TextStyle(fontSize: 48))))),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Color(0xCC000000)], begin: Alignment.topCenter, end: Alignment.bottomCenter))),
              if (verified) Positioned(top: 12, right: 12, child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.35), borderRadius: BorderRadius.circular(20), border: Border.all(color: ZovaColors.success.withOpacity(0.5))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.verified_rounded, color: ZovaColors.success, size: 13),
                      const SizedBox(width: 4),
                      const Text('Vérifiée', style: TextStyle(color: ZovaColors.success, fontSize: 11, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              )),
              Positioned(top: 12, left: 12, child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.35), borderRadius: BorderRadius.circular(20)),
                    child: Text(catEmoji + ' ${cat[0].toUpperCase()}${cat.substring(1)}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ),
              )),
            ]),
          ),

          Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700), maxLines: 2),
            const SizedBox(height: 6),
            Text(desc, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 14),

            // Progress bar (animée)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value, minHeight: 8,
                  backgroundColor: const Color(0xFF1e1e2e),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFFFF6B6B)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Text('${(progress * 100).toStringAsFixed(0)}% atteint', style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 12, fontWeight: FontWeight.w600)),
              const Spacer(),
              if (donors > 0) ...[
                SizedBox(
                  width: (donors > 3 ? 3 : donors) * 14.0 + 6,
                  height: 22,
                  child: Stack(children: [
                    for (int i = 0; i < (donors > 3 ? 3 : donors); i++)
                      Positioned(left: i * 14.0, child: Container(
                        width: 22, height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: ZovaColors.gradientPrimary,
                          border: Border.all(color: const Color(0xFF0E0E18), width: 2),
                        ),
                        child: const Icon(Icons.person_rounded, color: Colors.white, size: 12),
                      )),
                  ]),
                ),
                const SizedBox(width: 6),
              ],
              Text('$donors donateur${donors > 1 ? 's' : ''}', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
            ]),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('${_fmt(raised)} FCFA collectés', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
              Text('sur ${_fmt(goal)} FCFA', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
            ]),

            const SizedBox(height: 14),

            // Bouton don
            GestureDetector(
              onTap: onTap,
              child: Container(
                width: double.infinity, height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFF0050)]),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: const Color(0xFFFF0050).withOpacity(0.3), blurRadius: 12, offset: const Offset(0,4))],
                ),
                child: const Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('💝', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 8),
                  Text('Faire un don', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                ])),
              ),
            ),
          ])),
        ]),
      ),
    );
  }

  String _fmt(double n) {
    if (n >= 1000000) return '${(n/1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n/1000).toStringAsFixed(0)}K';
    return n.toStringAsFixed(0);
  }
}
