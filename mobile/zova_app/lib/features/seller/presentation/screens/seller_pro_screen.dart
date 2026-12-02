import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../../core/api/zova_api.dart';

class SellerProScreen extends ConsumerStatefulWidget {
  const SellerProScreen({super.key});
  @override
  ConsumerState<SellerProScreen> createState() => _SellerProScreenState();
}

class _SellerProScreenState extends ConsumerState<SellerProScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmer;
  Map<String, dynamic>? _status;
  bool _loading = true;
  bool _subscribing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final api = ref.read(zovaApiProvider);
      final r = await api.get('/seller/status');
      if (!mounted) return;
      setState(() {
        _status = r.data['status'] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _subscribe() async {
    HapticFeedback.heavyImpact();
    setState(() {
      _subscribing = true;
      _error = null;
    });
    try {
      final api = ref.read(zovaApiProvider);
      await api.post('/seller/subscribe-gold', data: {});
      if (!mounted) return;
      setState(() {
        _subscribing = false;
      });
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFF1A0A2E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            '🏆 Félicitations !',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
          ),
          content: const Text(
            'Vous êtes maintenant Vendeur Certifié Or !\nVotre badge doré est actif immédiatement.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _loadStatus();
              },
              child: const Text(
                'Super !',
                style: TextStyle(color: Color(0xFFFFD700)),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      String msg = 'Impossible de finaliser l\'abonnement. Réessayez.';
      if (e is DioException) {
        if (e.response?.statusCode == 401) {
          msg = 'Session expirée. Veuillez vous reconnecter.';
        } else {
          final data = e.response?.data;
          if (data is Map) {
            msg = data['error']?['message']?.toString() ?? data['message']?.toString() ?? msg;
          }
        }
      }
      setState(() {
        _subscribing = false;
        _error = msg;
      });
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isActive = _status?['status'] == 'active';
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D18),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Vendeur Certifié Or',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFFFD700)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedBuilder(
                    animation: _shimmer,
                    builder: (_, __) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF7C3AED),
                              const Color(0xFFFFD700).withOpacity(0.85),
                              const Color(0xFF7C3AED),
                            ],
                            stops: [0, _shimmer.value, 1],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFFD700).withOpacity(0.3),
                              blurRadius: 30,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.verified, color: Colors.white, size: 56),
                            const SizedBox(height: 12),
                            const Text(
                              'Vendeur Certifié Or',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (isActive)
                              const Text(
                                '✅ ACTIF',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            else
                              const Text(
                                '9 900 FCFA / mois',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    '🏆 Avantages exclusifs',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...[
                    ('🥇 Badge Or vérifié sur votre profil', 'Visible par tous les acheteurs — confiance maximale'),
                    ('🔝 Priorité dans les résultats de recherche', 'Vos produits apparaissent en premier'),
                    ('📊 Statistiques vendeur avancées', 'Conversion, vues, revenus en temps réel'),
                    ('💬 Support prioritaire 24/7', 'Réponse garantie en moins de 2h'),
                    ('🎯 Badge dans les vidéos Live', 'Montrez votre certification pendant vos lives'),
                    ('💰 Commission réduite sur les enchères', '5% au lieu de 8% sur vos enchères Flash'),
                  ].map((e) => _benefitTile(e.$1, e.$2)),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 4),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                      ),
                    ),
                  const SizedBox(height: 24),
                  if (!isActive)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _subscribing ? null : _subscribe,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          backgroundColor: const Color(0xFFFFD700),
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _subscribing
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.black,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                '🏆 Devenir Vendeur Certifié Or — 9 900 FCFA',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ),
                  if (isActive)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD700).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFFFD700).withOpacity(0.4),
                        ),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            '✅ Abonnement Actif',
                            style: TextStyle(
                              color: Color(0xFFFFD700),
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Prochain renouvellement: ${_formatDate(_status?['next_billing_at'])}',
                            style: const TextStyle(color: Colors.white54, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  String _formatDate(dynamic d) {
    if (d == null) return '—';
    final dt = DateTime.tryParse(d.toString());
    if (dt == null) return '—';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  Widget _benefitTile(String title, String sub) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    sub,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

