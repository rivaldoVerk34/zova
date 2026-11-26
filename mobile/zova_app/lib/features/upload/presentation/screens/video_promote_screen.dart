import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../core/api/zova_api.dart';
import '../../../../core/theme/app_theme.dart';

class VideoPromoteScreen extends ConsumerStatefulWidget {
  final String videoId;
  final String? videoThumbnail;
  final String? videoTitle;

  const VideoPromoteScreen({
    super.key,
    required this.videoId,
    this.videoThumbnail,
    this.videoTitle,
  });

  @override
  ConsumerState<VideoPromoteScreen> createState() => _VideoPromoteScreenState();
}

class _VideoPromoteScreenState extends ConsumerState<VideoPromoteScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _loading = true;
  String? _error;
  List<dynamic> _packages = [];
  List<dynamic> _myCampaigns = [];
  String _selectedPackageId = 'booster';
  String _selectedObjective = 'views';
  double _walletBalance = 0.0;
  bool _isLaunching = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final api = ref.read(zovaApiProvider);
      final results = await Future.wait([
        api.getPromotionPackages(),
        api.getMyPromotions(),
        api.getWallet(),
      ]);

      if (mounted) {
        setState(() {
          _packages = (results[0] as List?) ?? [];
          if (_packages.isNotEmpty && !_packages.any((p) => p['id'] == _selectedPackageId)) {
            _selectedPackageId = _packages.first['id'];
          }
          _myCampaigns = (results[1] as List?) ?? [];
          final wallet = results[2] as Map<String, dynamic>?;
          _walletBalance = double.tryParse(wallet?['balance']?.toString() ?? '0') ?? 0.0;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Impossible de charger les forfaits ZOVA Promote.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _launchSelectedPromotion() async {
    final pkg = _packages.firstWhere((p) => p['id'] == _selectedPackageId, orElse: () => null);
    if (pkg == null) return;

    final price = double.tryParse(pkg['price_fcfa']?.toString() ?? '0') ?? 0;
    if (_walletBalance < price) {
      _showRechargeDialog(price);
      return;
    }

    HapticFeedback.heavyImpact();
    setState(() => _isLaunching = true);

    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.launchPromotion(
        videoId: widget.videoId,
        packageId: _selectedPackageId,
      );

      if (mounted) {
        setState(() => _isLaunching = false);
        _showSuccessDialog(res);
        _loadData();
        _tabController.animateTo(1);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLaunching = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _showRechargeDialog(double requiredAmount) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1B1B2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.account_balance_wallet_outlined, color: ZovaColors.gold),
            SizedBox(width: 10),
            Text('Solde Insuffisant', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Votre solde actuel est de ${_walletBalance.toStringAsFixed(0)} FCFA. Ce forfait nécessite ${requiredAmount.toStringAsFixed(0)} FCFA. Voulez-vous recharger votre portefeuille ?',
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ZovaColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.push('/wallet');
            },
            child: const Text('Recharger'),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(Map<String, dynamic> campaign) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF131320),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFF5252).withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.rocket_launch_rounded, color: Color(0xFFFF5252), size: 48),
            ),
            const SizedBox(height: 16),
            const Text(
              'Campagne Activée ! 🚀',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Votre vidéo est désormais propulsée dans le flux Pour Toi prioritaire. Objectif garanti : ${campaign['target_views'] ?? ''} vues réelles.',
              style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: ZovaColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Voir mes performances'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0D14),
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.rocket_launch_rounded, color: Color(0xFFFF3B30), size: 22),
            SizedBox(width: 8),
            Text('ZOVA Promote', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFFF3B30),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: const [
            Tab(text: 'Booster la Vidéo'),
            Tab(text: 'Mes Campagnes'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF3B30)))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off_rounded, color: Colors.white54, size: 48),
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 16),
                      ElevatedButton(onPressed: _loadData, child: const Text('Réessayer')),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildPromoteTab(),
                    _buildCampaignsTab(),
                  ],
                ),
    );
  }

  Widget _buildPromoteTab() {
    final selectedPkg = _packages.firstWhere((p) => p['id'] == _selectedPackageId, orElse: () => null);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Target video preview header
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF161626),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: widget.videoThumbnail != null && widget.videoThumbnail!.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: widget.videoThumbnail!,
                          width: 50,
                          height: 70,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(color: Colors.black45, child: const Icon(Icons.videocam, color: Colors.white54)),
                        )
                      : Container(
                          width: 50,
                          height: 70,
                          color: const Color(0xFF232338),
                          child: const Icon(Icons.play_arrow_rounded, color: Colors.white70),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.videoTitle != null && widget.videoTitle!.isNotEmpty ? widget.videoTitle! : 'Vidéo sélectionnée',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.flash_on_rounded, size: 14, color: ZovaColors.gold),
                          const SizedBox(width: 4),
                          const Text('Algorithme de reach ultra-prioritaire', style: TextStyle(color: Colors.white60, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Objective selector
          const Text('1. Quel est votre objectif principal ?', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildObjectivePill('views', '🔥 Vues & Notoriété'),
              const SizedBox(width: 8),
              _buildObjectivePill('sales', '🛍️ Commandes Vendeur'),
            ],
          ),
          const SizedBox(height: 24),

          // Packages selection
          const Text('2. Choisissez votre pack de visibilité', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ..._packages.map((pkg) => _buildPackageCard(pkg)),
          const SizedBox(height: 20),

          // Wallet balance summary & action
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [const Color(0xFF1F1F35), const Color(0xFF161626)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Solde de votre portefeuille :', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    Text(
                      '${_walletBalance.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        color: selectedPkg != null && _walletBalance >= (selectedPkg['price_fcfa'] ?? 0) ? ZovaColors.success : Colors.amber,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF3B30),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 4,
                    ),
                    onPressed: _isLaunching ? null : _launchSelectedPromotion,
                    child: _isLaunching
                        ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                selectedPkg != null
                                    ? 'Activer pour ${(selectedPkg['price_fcfa'] ?? 0)} FCFA'
                                    : 'Booster maintenant',
                                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildObjectivePill(String id, String label) {
    final isSelected = _selectedObjective == id;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedObjective = id);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFF3B30).withOpacity(0.18) : const Color(0xFF161626),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? const Color(0xFFFF3B30) : Colors.white10,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white70,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPackageCard(dynamic pkg) {
    final id = pkg['id']?.toString() ?? '';
    final name = pkg['name']?.toString() ?? '';
    final views = (pkg['target_views'] as num?)?.toInt() ?? 0;
    final price = (pkg['price_fcfa'] as num?)?.toInt() ?? 0;
    final isSelected = _selectedPackageId == id;
    final isPopular = id == 'booster';

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedPackageId = id);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF221A28) : const Color(0xFF161626),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFFF3B30) : Colors.white12,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFFF3B30).withOpacity(0.2) : const Color(0xFF232338),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                color: isSelected ? const Color(0xFFFF3B30) : Colors.white38,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      if (isPopular) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFB800),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('POPULAIRE', style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.w900)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.remove_red_eye_outlined, size: 14, color: ZovaColors.success),
                      const SizedBox(width: 4),
                      Text(
                        '+${_formatViews(views)} vues garanties',
                        style: const TextStyle(color: ZovaColors.success, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              '$price FCFA',
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCampaignsTab() {
    if (_myCampaigns.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.campaign_outlined, color: Colors.white24, size: 64),
            const SizedBox(height: 16),
            const Text('Aucune campagne active', style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Boostez une vidéo pour apparaître ici.', style: TextStyle(color: Colors.white38, fontSize: 13)),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF3B30)),
              onPressed: () => _tabController.animateTo(0),
              child: const Text('Lancer une campagne'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _myCampaigns.length,
      itemBuilder: (ctx, i) {
        final c = _myCampaigns[i];
        final delivered = (c['delivered_views'] as num?)?.toInt() ?? 0;
        final target = (c['target_views'] as num?)?.toInt() ?? 1;
        final progress = (delivered / target).clamp(0.0, 1.0);
        final status = c['status']?.toString() ?? 'active';

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF161626),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: status == 'active' ? Colors.greenAccent : Colors.white38,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        status == 'active' ? 'EN DIFFUSION' : 'TERMINÉE',
                        style: TextStyle(
                          color: status == 'active' ? Colors.greenAccent : Colors.white54,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Budget: ${(c['budget_fcfa'] ?? 0)} FCFA',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('$delivered / $target vues', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  Text('${(progress * 100).toStringAsFixed(0)}%', style: const TextStyle(color: Color(0xFFFF3B30), fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: const Color(0xFF28283E),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFF3B30)),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatViews(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(count % 1000 == 0 ? 0 : 1)}k';
    }
    return count.toString();
  }
}
