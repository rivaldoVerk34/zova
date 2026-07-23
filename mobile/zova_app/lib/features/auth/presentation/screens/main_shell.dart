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
    if (loc.startsWith('/discover')) return 1;
    if (loc.startsWith('/profile'))  return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _getIndex(context);

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: SizedBox(
        height: 90,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: Container(
                height: 62,
                decoration: BoxDecoration(
                  color: ZovaColors.bg2,
                  border: const Border(top: BorderSide(color: ZovaColors.bg4, width: 0.5)),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, -6))],
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(child: _NavItem(icon: Icons.home_rounded,       label: 'Feed',      active: idx == 0, onTap: () => context.go('/feed'))),
                      const SizedBox(width: 72),
                      Expanded(child: _NavItem(icon: Icons.grid_view_rounded,  label: 'Découvrir', active: idx == 1, onTap: () => context.go('/discover'))),
                      Expanded(child: _NavItem(icon: Icons.person_rounded,     label: 'Profil',    active: idx == 2, onTap: () => context.go('/profile'))),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              child: _FloatingAddButton(onTap: () => context.go('/upload')),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon; final String label; final bool active; final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: active ? ZovaColors.primary.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: active ? ZovaColors.primary : ZovaColors.text3Dark, size: 24),
      ),
      Text(label, style: TextStyle(fontSize: 10, color: active ? ZovaColors.primary : ZovaColors.text3Dark, fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
    ]),
  );
}

class _FloatingAddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _FloatingAddButton({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 58, height: 58,
      decoration: BoxDecoration(
        gradient: ZovaColors.gradientPrimary,
        shape: BoxShape.circle,
        border: Border.all(color: ZovaColors.bg1, width: 4),
        boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.5), blurRadius: 20, offset: const Offset(0, 6))],
      ),
      child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
    ),
  );
}
