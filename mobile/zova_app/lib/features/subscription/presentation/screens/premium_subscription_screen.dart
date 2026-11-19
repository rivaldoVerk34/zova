import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class PremiumSubscriptionScreen extends ConsumerStatefulWidget {
  const PremiumSubscriptionScreen({super.key});

  @override
  ConsumerState<PremiumSubscriptionScreen> createState() => _PremiumSubscriptionScreenState();
}

class _PremiumSubscriptionScreenState extends ConsumerState<PremiumSubscriptionScreen> {
  String _selectedTier = 'annual'; // 'monthly' | 'annual'
  bool _loading = true;
  bool _subscribing = false;
  Map<String, dynamic>? _subStatus;
  List<dynamic> _tiers = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final api = ref.read(zovaApiProvider);
      final results = await Future.wait([
        api.getMySubscription(),
        api.getSubscriptionTiers(),
      ]);
      if (mounted) {
        setState(() {
          _subStatus = results[0] as Map<String, dynamic>;
          _tiers = results[1] as List<dynamic>;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _subscribe() async {
    HapticFeedback.mediumImpact();
    setState(() => _subscribing = true);
    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.subscribeToVip(_selectedTier);
      if (mounted) {
        setState(() => _subscribing = false);
        HapticFeedback.heavyImpact();
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: const Color(0xFF141424),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFFFD700))),
            title: const Row(children: [
              Text('👑', style: TextStyle(fontSize: 28)),
              SizedBox(width: 10),
              Text('Bienvenue VIP Gold !', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
            content: Text(
              res['message'] as String? ?? 'Votre pass VIP Gold est activé avec succès !',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _loadData();
                },
                child: const Text('Super !', style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _subscribing = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    }
  }

  Future<void> _cancelRenew() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF141424),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Désactiver le renouvellement ?', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: const Text(
          'Vos avantages VIP resteront actifs jusqu\'à la fin de la période en cours.',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Garder', style: TextStyle(color: Colors.white))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Désactiver', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );

    if (confirm != true) return;
    try {
      await ref.read(zovaApiProvider).cancelSubscription();
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Renouvellement automatique désactivé'),
          backgroundColor: Color(0xFF1E1E2E),
        ));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = _subStatus?['is_premium'] == true;
    final premiumUntil = _subStatus?['premium_until'] as String?;

    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Retour',
        ),
        title: const Text(
          'Club VIP ZOVA Gold',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Syne'),
        ),
        centerTitle: true,
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD700)))
        : SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Header VIP Crown
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: const Color(0xFFFFD700).withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: const Center(child: Text('👑', style: TextStyle(fontSize: 40))),
                ),
                const SizedBox(height: 14),
                Text(
                  isPremium ? 'Vous êtes Membre VIP Gold' : 'Passez à la Vitesse Supérieure',
                  style: GoogleFonts.syne(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  isPremium
                    ? 'Actif jusqu\'au ${premiumUntil != null ? DateTime.tryParse(premiumUntil)?.toLocaleDateString() ?? premiumUntil : 'indéterminé'}'
                    : 'Maximisez vos revenus, vos vues et bénéficiez d\'avantages exclusifs',
                  style: GoogleFonts.dmSans(color: ZovaColors.text2Dark, fontSize: 13),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 24),

                if (isPremium) ...[
                  // Carte statut actif
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2E2205), Color(0xFF141424)],
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(children: [
                          Icon(Icons.stars_rounded, color: Color(0xFFFFD700), size: 24),
                          SizedBox(width: 8),
                          Text('Avantages VIP Actifs', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        ]),
                        const SizedBox(height: 12),
                        _buildPerkItem('⚡ 0% frais sur tous vos retraits portefeuille'),
                        _buildPerkItem('🚀 +30% boost de visibilité dans le feed'),
                        _buildPerkItem('👑 Badge VIP Gold affiché sur vos vidéos & profils'),
                        _buildPerkItem('🎥 Effet d\'entrée VIP spectaculaire dans les lives'),
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: _cancelRenew,
                          child: const Text('Gérer ou désactiver le renouvellement', style: TextStyle(color: Colors.white54, fontSize: 12, decoration: TextDecoration.underline)),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  // Sélecteur de forfait (Mensuel vs Annuel)
                  Row(children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTier = 'annual'),
                        child: _buildTierCard(
                          title: 'Annuel',
                          price: '49 900 FCFA',
                          period: '/ an',
                          badge: '2 MOIS OFFERTS 🔥',
                          isSelected: _selectedTier == 'annual',
                          subtext: 'Soit ~4 150 F/mois • 600 Coins',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTier = 'monthly'),
                        child: _buildTierCard(
                          title: 'Mensuel',
                          price: '4 990 FCFA',
                          period: '/ mois',
                          isSelected: _selectedTier == 'monthly',
                          subtext: 'Sans engagement • 50 Coins',
                        ),
                      ),
                    ),
                  ]),

                  const SizedBox(height: 24),

                  // Liste des avantages exclusifs
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E0E18),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF1E1E2E)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Ce que comprend le Club VIP :', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 14),
                        _buildPerkItem('👑 Badge VIP Gold officiel sur votre profil et commentaires'),
                        _buildPerkItem('⚡ 0% de frais de retrait portefeuille (Économisez 1.5% à chaque retrait)'),
                        _buildPerkItem('🚀 Boost algorithmique de vos vidéos (+30% de portée supplémentaire)'),
                        _buildPerkItem('🎁 Coins offerts chaque période (50 à 600 ZOVA Coins)'),
                        _buildPerkItem('🎥 Animation spectaculaire lors de votre entrée dans les lives'),
                        _buildPerkItem('🛍️ Badge "Vendeur Recommandé" certifié pour votre boutique'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Bouton d'adhésion
                  GestureDetector(
                    onTap: _subscribing ? null : _subscribe,
                    child: Container(
                      width: double.infinity, height: 56,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                          begin: Alignment.centerLeft, end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(color: const Color(0xFFFFD700).withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6)),
                        ],
                      ),
                      child: Center(
                        child: _subscribing
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.black87, strokeWidth: 2.5))
                          : Text(
                              'Rejoindre le Club VIP (${_selectedTier == 'annual' ? '49 900 FCFA' : '4 990 FCFA'})',
                              style: const TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'Syne'),
                            ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 32),
              ],
            ),
          ),
    );
  }

  Widget _buildTierCard({
    required String title,
    required String price,
    required String period,
    String? badge,
    required bool isSelected,
    required String subtext,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF2A2005) : const Color(0xFF0E0E18),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected ? const Color(0xFFFFD700) : const Color(0xFF1E1E2E),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (badge != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFFFFD700), borderRadius: BorderRadius.circular(10)),
              child: Text(badge, style: const TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 8),
          ],
          Text(title, style: TextStyle(color: isSelected ? Colors.white : Colors.white70, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(price, style: const TextStyle(color: Color(0xFFFFD700), fontSize: 17, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
              Text(period, style: const TextStyle(color: Colors.white54, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 6),
          Text(subtext, style: const TextStyle(color: Colors.white54, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildPerkItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3))),
        ],
      ),
    );
  }
}

extension on DateTime {
  String toLocaleDateString() {
    return '${day.toString().padLeft(2, '0')}/${month.toString().padLeft(2, '0')}/$year';
  }
}

