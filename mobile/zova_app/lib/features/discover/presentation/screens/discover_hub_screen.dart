import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';

class DiscoverHubScreen extends StatelessWidget {
  const DiscoverHubScreen({super.key});

  static const _items = [
    (icon: Icons.savings_rounded,       label: 'Tontine',   route: '/tontines',   color: Color(0xFF7C4DFF)),
    (icon: Icons.favorite_rounded,      label: 'Dons',      route: '/charities',  color: Color(0xFFFF6B6B)),
    (icon: Icons.gavel_rounded,         label: 'Enchères',  route: '/auctions',   color: Color(0xFFFFB300)),
    (icon: Icons.bolt_rounded,          label: 'Flash Sales',route: '/flash-sales',color: Color(0xFFFF4081)),
    (icon: Icons.account_balance_wallet_rounded, label: 'Portefeuille', route: '/wallet', color: Color(0xFF00E5A0)),
    (icon: Icons.groups_rounded,        label: 'Ambassadeur',route: '/ambassador',color: Color(0xFF448AFF)),
    (icon: Icons.public_rounded,        label: 'Impact',    route: '/impact',     color: Color(0xFF00BCD4)),
    (icon: Icons.dashboard_rounded,     label: 'Créateur',  route: '/creator',    color: Color(0xFFAB47BC)),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      appBar: AppBar(
        backgroundColor: ZovaColors.bg1,
        elevation: 0,
        title: const Text('Découvrir', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.3,
        ),
        itemCount: _items.length,
        itemBuilder: (context, i) {
          final item = _items[i];
          return _DiscoverTile(
            icon: item.icon,
            label: item.label,
            color: item.color,
            onTap: () => context.push(item.route),
          );
        },
      ),
    );
  }
}

class _DiscoverTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _DiscoverTile({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: ZovaColors.bg2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ZovaColors.bg4, width: 0.5),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 24),
            ),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
