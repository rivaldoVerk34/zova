import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/i18n/app_localizations.dart';

class MainShell extends ConsumerStatefulWidget {
  final Widget child;
  const MainShell({super.key, required this.child});
  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _getIndex(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc.startsWith('/feed')) return 0;
    if (loc.startsWith('/explore')) return 1;
    if (loc.startsWith('/messages')) return 3;
    if (loc.startsWith('/profile')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _getIndex(context);
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      extendBody: true,
      body: widget.child,
      bottomNavigationBar: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: 64 + bottomPad,
            decoration: BoxDecoration(
              color: const Color(0xFF0A0D18).withOpacity(0.78),
              border: Border(
                top: BorderSide(color: Colors.white.withOpacity(0.10), width: 0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 24,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _NavItem(
                      icon: Icons.home_rounded,
                      label: AppTranslations.text(context, 'nav_home', 'Accueil'),
                      active: idx == 0,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        context.go('/feed');
                      },
                    ),
                    _NavItem(
                      icon: Icons.store_rounded,
                      label: AppTranslations.text(context, 'nav_explore', 'Explorer'),
                      active: idx == 1,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        context.go('/explore');
                      },
                    ),
                    // Bouton Central + (Publier)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        context.push('/upload');
                      },
                      child: Container(
                        width: 50,
                        height: 36,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: ZovaColors.gradientPrimary,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00FFD1).withOpacity(0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
                      ),
                    ),
                    _NavItem(
                      icon: Icons.chat_bubble_rounded,
                      label: AppTranslations.text(context, 'nav_messages', 'Messages'),
                      active: idx == 3,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        context.go('/messages');
                      },
                    ),
                    _NavItem(
                      icon: Icons.person_rounded,
                      label: AppTranslations.text(context, 'nav_profile', 'Profil'),
                      active: idx == 4,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        context.go('/profile');
                      },
                    ),
                  ],
                ),
              ),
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
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF00FFD1);
    const inactiveColor = Color(0xFF7E849C);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: 3,
              width: active ? 24 : 0,
              margin: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                color: activeColor,
                borderRadius: BorderRadius.circular(2),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: activeColor.withOpacity(0.75),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
            Icon(
              icon,
              color: active ? activeColor : inactiveColor,
              size: active ? 25 : 22,
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? activeColor : inactiveColor,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
