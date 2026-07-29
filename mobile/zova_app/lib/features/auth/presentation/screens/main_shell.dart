import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';

class MainShell extends ConsumerStatefulWidget {
  final Widget child;
  const MainShell({super.key, required this.child});
  @override ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _getIndex(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc.startsWith('/feed'))     return 0;
    if (loc.startsWith('/explore'))  return 1;
    if (loc.startsWith('/messages')) return 3;
    if (loc.startsWith('/profile'))  return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _getIndex(context);

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: Container(
        height: 62 + MediaQuery.of(context).padding.bottom,
        decoration: BoxDecoration(
          color: const Color(0xFF0D0D15),
          border: const Border(top: BorderSide(color: Color(0xFF1E1E2E), width: 0.5)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20, offset: const Offset(0, -4)),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(icon: Icons.home_rounded,    label: 'Accueil',  active: idx == 0, onTap: () => context.go('/feed')),
                _NavItem(icon: Icons.search_rounded,  label: 'Explorer', active: idx == 1, onTap: () => context.go('/explore')),
                // Bouton Central + (Publier)
                GestureDetector(
                  onTap: () => context.push('/upload'),
                  child: Container(
                    width: 48, height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: ZovaColors.gradientPrimary,
                      boxShadow: [
                        BoxShadow(color: ZovaColors.primary.withOpacity(0.5), blurRadius: 12, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
                  ),
                ),
                _NavItem(icon: Icons.chat_bubble_outline_rounded, label: 'Messages', active: idx == 3, onTap: () => context.go('/messages')),
                _NavItem(icon: Icons.person_outline_rounded, label: 'Profil', active: idx == 4, onTap: () => context.go('/profile')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: SizedBox(
      width: 64,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              icon,
              color: active ? ZovaColors.primary : const Color(0xFF6B6B8A),
              size: active ? 26 : 24,
            ),
          ),
          const SizedBox(height: 2),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              fontSize: 10,
              fontWeight: active ? FontWeight.w700 : FontWeight.w400,
              color: active ? ZovaColors.primary : const Color(0xFF6B6B8A),
            ),
            child: Text(label),
          ),
        ],
      ),
    ),
  );
}
