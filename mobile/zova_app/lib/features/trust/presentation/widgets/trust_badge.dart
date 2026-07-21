import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Provider
final trustScoreProvider = FutureProvider.family.autoDispose<Map<String,dynamic>, String>((ref, sellerId) async {
  try {
    return await ref.read(zovaApiProvider).getTrustScore(sellerId);
  } catch (_) { return {'score': 0, 'badge': 'new', 'total_reviews': 0, 'delivery_rate': 0}; }
});

// Badge compact — pour les cards produit/profil
class TrustBadge extends ConsumerWidget {
  final String sellerId;
  final bool showScore;
  const TrustBadge({super.key, required this.sellerId, this.showScore = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trustScoreProvider(sellerId));
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        final badge = data['badge'] as String? ?? 'new';
        final score = double.tryParse(data['score']?.toString() ?? '0') ?? 0;
        if (badge == 'new') return const SizedBox.shrink();
        final info = _badgeInfo(badge);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: (info['color'] as Color).withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: (info['color'] as Color).withOpacity(0.4)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(info['emoji'] as String, style: const TextStyle(fontSize: 11)),
            const SizedBox(width: 4),
            Text(info['label'] as String, style: TextStyle(color: info['color'] as Color, fontSize: 10, fontWeight: FontWeight.w700)),
            if (showScore) ...[
              const SizedBox(width: 4),
              Text('${score.toStringAsFixed(0)}%', style: TextStyle(color: (info['color'] as Color).withOpacity(0.7), fontSize: 9)),
            ],
          ]),
        );
      },
    );
  }

  Map<String,dynamic> _badgeInfo(String badge) {
    switch (badge) {
      case 'elite':    return {'emoji': '👑', 'label': 'ELITE',    'color': const Color(0xFFFF6B00)};
      case 'platinum': return {'emoji': '💎', 'label': 'PLATINUM', 'color': const Color(0xFF00B4D8)};
      case 'gold':     return {'emoji': '🥇', 'label': 'GOLD',     'color': ZovaColors.gold};
      case 'silver':   return {'emoji': '🥈', 'label': 'SILVER',   'color': const Color(0xFFAAAAAA)};
      case 'bronze':   return {'emoji': '🥉', 'label': 'BRONZE',   'color': const Color(0xFFCD7F32)};
      default:         return {'emoji': '🆕', 'label': 'NOUVEAU',  'color': ZovaColors.text3Dark};
    }
  }
}

// Widget complet — pour la page profil vendeur
class TrustScoreCard extends ConsumerWidget {
  final String sellerId;
  const TrustScoreCard({super.key, required this.sellerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trustScoreProvider(sellerId));
    return async.when(
      loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2))),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        final badge       = data['badge']         as String? ?? 'new';
        final score       = double.tryParse(data['score']?.toString()         ?? '0') ?? 0;
        final reviews     = int.tryParse(data['total_reviews']?.toString()    ?? '0') ?? 0;
        final delivRate   = double.tryParse(data['delivery_rate']?.toString() ?? '0') ?? 0;
        final info        = _badgeInfo(badge);
        final reviewList  = (data['reviews'] as List?) ?? [];

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0E0E18),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: (info['color'] as Color).withOpacity(0.3)),
          ),
          child: Column(children: [
            // Header score
            Padding(padding: const EdgeInsets.all(16), child: Row(children: [
              // Score circulaire
              Stack(alignment: Alignment.center, children: [
                SizedBox(width: 70, height: 70,
                  child: CircularProgressIndicator(
                    value: score / 100, strokeWidth: 6,
                    backgroundColor: const Color(0xFF1e1e2e),
                    valueColor: AlwaysStoppedAnimation(info['color'] as Color),
                  )),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${score.toStringAsFixed(0)}', style: TextStyle(color: info['color'] as Color, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
                  Text('/100', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 9)),
                ]),
              ]),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(info['emoji'] as String, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 6),
                  Text('Vendeur ${info['label']}', style: TextStyle(color: info['color'] as Color, fontSize: 14, fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 6),
                _StatRow(Icons.star_rounded, Colors.amber, '$reviews avis clients'),
                const SizedBox(height: 3),
                _StatRow(Icons.local_shipping_outlined, ZovaColors.success, '${delivRate.toStringAsFixed(0)}% taux livraison'),
              ])),
            ])),

            // Barres de stats
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(children: [
              _ScoreBar('Satisfaction', score / 100, info['color'] as Color),
              const SizedBox(height: 8),
              _ScoreBar('Livraison', delivRate / 100, ZovaColors.success),
              const SizedBox(height: 8),
              _ScoreBar('Réputation', (reviews / 50).clamp(0, 1), ZovaColors.primary),
            ])),

            // Divider
            const Divider(color: Color(0xFF1e1e2e), height: 1),

            // Avis récents
            if (reviewList.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Avis clients', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                ...reviewList.take(3).map((r) {
                  final review = r as Map;
                  final rating  = int.tryParse(review['rating']?.toString() ?? '0') ?? 0;
                  final comment = review['comment'] as String? ?? '';
                  final buyer   = review['buyer_username'] as String? ?? 'acheteur';
                  return Padding(padding: const EdgeInsets.only(bottom: 10), child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        ...List.generate(5, (i) => Icon(i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: Colors.amber, size: 14)),
                        const SizedBox(width: 8),
                        Text('@$buyer', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11)),
                      ]),
                      if (comment.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(comment, style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                    ]),
                  ));
                }),
              ])),
            ],
          ]),
        );
      },
    );
  }

  Map<String,dynamic> _badgeInfo(String badge) {
    switch (badge) {
      case 'elite':    return {'emoji': '👑', 'label': 'ELITE',    'color': const Color(0xFFFF6B00)};
      case 'platinum': return {'emoji': '💎', 'label': 'PLATINUM', 'color': const Color(0xFF00B4D8)};
      case 'gold':     return {'emoji': '🥇', 'label': 'GOLD',     'color': ZovaColors.gold};
      case 'silver':   return {'emoji': '🥈', 'label': 'SILVER',   'color': const Color(0xFFAAAAAA)};
      case 'bronze':   return {'emoji': '🥉', 'label': 'BRONZE',   'color': const Color(0xFFCD7F32)};
      default:         return {'emoji': '🆕', 'label': 'NOUVEAU',  'color': ZovaColors.text3Dark};
    }
  }
}

class _StatRow extends StatelessWidget {
  final IconData icon; final Color color; final String text;
  const _StatRow(this.icon, this.color, this.text);
  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, color: color, size: 13),
    const SizedBox(width: 5),
    Text(text, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11)),
  ]);
}

class _ScoreBar extends StatelessWidget {
  final String label; final double value; final Color color;
  const _ScoreBar(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Row(children: [
    SizedBox(width: 80, child: Text(label, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11))),
    Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(value: value.clamp(0.0, 1.0), minHeight: 6,
        backgroundColor: const Color(0xFF1e1e2e), valueColor: AlwaysStoppedAnimation(color)))),
    const SizedBox(width: 8),
    Text('${(value * 100).toStringAsFixed(0)}%', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
  ]);
}
