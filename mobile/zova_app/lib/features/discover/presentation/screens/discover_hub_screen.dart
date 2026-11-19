import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';

class _DiscoverItem {
  final IconData icon;
  final String label;
  final String subtitle;
  final String route;
  final Color color;
  const _DiscoverItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.route,
    required this.color,
  });
}

class _DiscoverSection {
  final String title;
  final List<_DiscoverItem> items;
  const _DiscoverSection(this.title, this.items);
}

class DiscoverHubScreen extends StatelessWidget {
  const DiscoverHubScreen({super.key});

  static const _sections = [
    _DiscoverSection('Communauté & Social', [
      _DiscoverItem(icon: Icons.live_tv_rounded,    label: 'Live',        subtitle: 'Diffuse en direct',     route: '/live',        color: Color(0xFFFF3B5C)),
      _DiscoverItem(icon: Icons.groups_rounded,      label: 'Ambassadeur', subtitle: 'Parraine et gagne',     route: '/ambassador',  color: Color(0xFF448AFF)),
      _DiscoverItem(icon: Icons.favorite_rounded,    label: 'Dons',        subtitle: 'Soutiens une cause',    route: '/charities',   color: Color(0xFFFF6B6B)),
      _DiscoverItem(icon: Icons.public_rounded,      label: 'Impact',      subtitle: 'ZOVA en chiffres',      route: '/impact',      color: Color(0xFF00BCD4)),
    ]),
    _DiscoverSection('Finance & Commerce', [
      _DiscoverItem(icon: Icons.casino_rounded,      label: 'Roue & Gains', subtitle: 'ZOVA Coins gratuits',   route: '/rewards/wheel', color: Color(0xFFFFB300)),
      _DiscoverItem(icon: Icons.qr_code_scanner_rounded, label: 'Séquestre QR', subtitle: 'Scan & Déblocage P2P', route: '/escrow/qr', color: Color(0xFF00E5A0)),
      _DiscoverItem(icon: Icons.savings_rounded,     label: 'Tontine',      subtitle: 'Épargne collective',   route: '/tontines',    color: Color(0xFF7C4DFF)),
      _DiscoverItem(icon: Icons.gavel_rounded,       label: 'Enchères',     subtitle: 'Enchères en direct',   route: '/auctions',    color: Color(0xFFFFB300)),
      _DiscoverItem(icon: Icons.bolt_rounded,        label: 'Flash Sales',  subtitle: 'Offres limitées',      route: '/flash-sales', color: Color(0xFFFF4081)),
      _DiscoverItem(icon: Icons.account_balance_wallet_rounded, label: 'Portefeuille', subtitle: 'Solde & retraits', route: '/wallet', color: Color(0xFF00E5A0)),
    ]),
    _DiscoverSection('Espace Créateur', [
      _DiscoverItem(icon: Icons.dashboard_rounded,   label: 'Dashboard',    subtitle: 'Tes statistiques',     route: '/creator',     color: Color(0xFFAB47BC)),
      _DiscoverItem(icon: Icons.storefront_rounded,  label: 'Ma Boutique',  subtitle: 'Gérer tes produits',   route: '/explore',     color: Color(0xFF26A69A)),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: ZovaColors.bg1,
            elevation: 0,
            pinned: true,
            expandedHeight: 120,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              title: ShaderMask(
                shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                child: const Text('Découvrir',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 26, fontFamily: 'Syne')),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [ZovaColors.primary.withOpacity(0.12), ZovaColors.bg1],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),
          for (final section in _sections) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Text(section.title,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.15,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final item = section.items[i];
                    return _DiscoverTile(item: item, onTap: () => context.push(item.route));
                  },
                  childCount: section.items.length,
                ),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

class _DiscoverTile extends StatefulWidget {
  final _DiscoverItem item;
  final VoidCallback onTap;
  const _DiscoverTile({required this.item, required this.onTap});

  @override
  State<_DiscoverTile> createState() => _DiscoverTileState();
}

class _DiscoverTileState extends State<_DiscoverTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          decoration: BoxDecoration(
            color: ZovaColors.bg2,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ZovaColors.bg4, width: 0.5),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    colors: [item.color.withOpacity(0.28), item.color.withOpacity(0.08)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [BoxShadow(color: item.color.withOpacity(0.18), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Icon(item.icon, color: item.color, size: 22),
              ),
              const SizedBox(height: 12),
              Text(item.label,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(item.subtitle,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}
