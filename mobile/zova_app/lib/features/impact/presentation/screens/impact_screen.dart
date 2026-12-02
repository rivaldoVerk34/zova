import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

final _impactProvider = FutureProvider.autoDispose<Map<String,dynamic>>((ref) async {
  return ref.read(zovaApiProvider).getImpactMetrics();
});

class ImpactScreen extends ConsumerWidget {
  const ImpactScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_impactProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(child: Column(children: [
        // Header
        Padding(padding: const EdgeInsets.fromLTRB(16,12,16,16), child: Row(children: [
          GestureDetector(onTap: () => Navigator.pop(context),
            child: Container(width:40, height:40,
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ShaderMask(shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
              child: const Text('Impact ZOVA 🌍', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
            Text('Données réelles · Mis à jour quotidiennement', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: ZovaColors.success.withOpacity(0.3))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 6, height: 6, decoration: const BoxDecoration(color: ZovaColors.success, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              const Text('LIVE', style: TextStyle(color: ZovaColors.success, fontSize: 10, fontWeight: FontWeight.w700)),
            ]),
          ),
        ])),

        Expanded(child: async.when(
          loading: () => const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)),
          error: (_, __) => const Center(child: Text('Erreur', style: TextStyle(color: Colors.white))),
          data: (data) {
            final m = data['metrics'] as Map<String,dynamic>? ?? {};
            final topCreators = (data['topCreators'] as List?) ?? [];
            final topCharities = (data['topCharities'] as List?) ?? [];
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                // Hero metric
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [ZovaColors.primary.withOpacity(0.2), ZovaColors.secondary.withOpacity(0.1)]),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: ZovaColors.primary.withOpacity(0.3)),
                  ),
                  child: Column(children: [
                    const Text('💰', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 8),
                    ShaderMask(shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                      child: Text(_fmtMoney(double.tryParse(m['total_gmv']?.toString() ?? '0') ?? 0),
                        style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
                    const Text('Volume de transactions total (GMV)', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text('via Mobile Money MTN · Orange · Wave', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                  ]),
                ),

                const SizedBox(height: 16),

                // Grille métriques responsive (mobile & desktop)
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisExtent: 118,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  children: [
                    _MetricCard('👥', 'Utilisateurs', _fmt(int.tryParse(m['total_users']?.toString() ?? '0') ?? 0), ZovaColors.primary),
                    _MetricCard('🎬', 'Créateurs actifs', _fmt(int.tryParse(m['active_creators']?.toString() ?? '0') ?? 0), ZovaColors.accent),
                    _MetricCard('📦', 'Commandes', _fmt(int.tryParse(m['total_orders']?.toString() ?? '0') ?? 0), ZovaColors.success),
                    _MetricCard('💝', 'Dons collectés', _fmtMoney(double.tryParse(m['total_donations']?.toString() ?? '0') ?? 0), const Color(0xFFFF6B6B)),
                    _MetricCard('💼', 'Emplois créés', m['jobs_created'] == null ? '—' : _fmt(int.tryParse(m['jobs_created'].toString()) ?? 0), ZovaColors.gold),
                    _MetricCard('🌍', 'Pays atteints', '${m['countries_reached'] ?? 0}', ZovaColors.secondary),
                    _MetricCard('👩‍💼', 'Femmes entrepreneurs', m['women_entrepreneurs'] == null ? '—' : _fmt(int.tryParse(m['women_entrepreneurs'].toString()) ?? 0), const Color(0xFFFF69B4)),
                    _MetricCard('🎓', 'Jeunes créateurs', m['youth_entrepreneurs'] == null ? '—' : _fmt(int.tryParse(m['youth_entrepreneurs'].toString()) ?? 0), ZovaColors.primary),
                  ],
                ),

                const SizedBox(height: 20),

                // Top créateurs
                if (topCreators.isNotEmpty) ...[
                  _SectionTitle('🏆 Top créateurs'),
                  const SizedBox(height: 10),
                  ...topCreators.asMap().entries.map((e) {
                    final i = e.key;
                    final c = e.value as Map;
                    final medals = ['🥇','🥈','🥉'];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
                      child: Row(children: [
                        Text(i < 3 ? medals[i] : '${i+1}', style: TextStyle(fontSize: i < 3 ? 22 : 14, color: ZovaColors.text3Dark)),
                        const SizedBox(width: 12),
                        Container(width: 36, height: 36, decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
                          child: Center(child: Text((c['username'] as String? ?? 'U')[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)))),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('@${c['username']}', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                          Text('${c['orders']} commandes', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                        ])),
                        ShaderMask(shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                          child: Text(_fmtMoney(double.tryParse(c['revenue']?.toString() ?? '0') ?? 0),
                            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800))),
                      ]),
                    );
                  }),
                ],

                const SizedBox(height: 20),

                // Top associations
                if (topCharities.isNotEmpty) ...[
                  _SectionTitle('💝 Top associations'),
                  const SizedBox(height: 10),
                  ...topCharities.map((c) {
                    final charity = c as Map;
                    final raised = double.tryParse(charity['total_raised']?.toString() ?? '0') ?? 0;
                    final donors = int.tryParse(charity['donor_count']?.toString() ?? '0') ?? 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
                      child: Row(children: [
                        const Text('💝', style: TextStyle(fontSize: 24)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(charity['name'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('$donors donateurs', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                        ])),
                        Text('${_fmtMoney(raised)} FCFA', style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 13, fontWeight: FontWeight.w700)),
                      ]),
                    );
                  }),
                ],

                const SizedBox(height: 20),

                // Note légale
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
                  child: Column(children: [
                    Row(children: [
                      const Icon(Icons.verified_outlined, color: ZovaColors.success, size: 16),
                      const SizedBox(width: 8),
                      const Text('Données certifiées', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 6),
                    Text('Ces métriques sont calculées en temps réel depuis notre base de données PostgreSQL. Disponibles pour les investisseurs, bailleurs de fonds et partenaires institutionnels.', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11, height: 1.5)),
                    const SizedBox(height: 10),
                    Row(children: [
                      _Tag('GGGI Partenaire'),
                      const SizedBox(width: 8),
                      _Tag('KOICA Lauréat'),
                      const SizedBox(width: 8),
                      _Tag('SDG Aligned'),
                    ]),
                  ]),
                ),
                const SizedBox(height: 24),
              ]),
            );
          },
        )),
      ])),
    );
  }

  String _fmt(int n) {
    if (n >= 1000000) return '${(n/1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n/1000).toStringAsFixed(0)}K';
    return '$n';
  }

  String _fmtMoney(double n) {
    if (n >= 1000000) return '${(n/1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n/1000).toStringAsFixed(0)}K';
    return n.toStringAsFixed(0);
  }
}

class _MetricCard extends StatelessWidget {
  final String emoji, label, value; final Color color;
  const _MetricCard(this.emoji, this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(emoji, style: const TextStyle(fontSize: 24)),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
        Text(label, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 10, height: 1.3)),
      ]),
    ]),
  );
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Align(alignment: Alignment.centerLeft,
    child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)));
}

class _Tag extends StatelessWidget {
  final String label;
  const _Tag(this.label);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: ZovaColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: ZovaColors.primary.withOpacity(0.3))),
    child: Text(label, style: const TextStyle(color: ZovaColors.primary, fontSize: 9, fontWeight: FontWeight.w700)),
  );
}
