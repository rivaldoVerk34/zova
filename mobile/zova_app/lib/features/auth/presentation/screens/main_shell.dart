import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class MainShell extends ConsumerStatefulWidget {
  final Widget child;
  const MainShell({super.key, required this.child});
  @override ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _unreadNotifs = 0;

  @override
  void initState() {
    super.initState();
    _loadUnread();
  }

  Future<void> _loadUnread() async {
    try {
      final data = await ref.read(zovaApiProvider).getNotifications();
      final unread = (data as List).where((n) => n['is_read'] == false).length;
      if (mounted) setState(() => _unreadNotifs = unread);
    } catch (_) {}
  }

  int _getIndex(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc.startsWith('/feed'))    return 0;
    if (loc.startsWith('/explore')) return 1;
    if (loc.startsWith('/live'))    return 3;
    if (loc.startsWith('/profile')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _getIndex(context);

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: ZovaColors.bg2,
          border: const Border(top: BorderSide(color: ZovaColors.bg4, width: 0.5)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, -5))],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 62,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(icon: Icons.home_rounded,    label: 'Feed',    active: idx == 0, onTap: () => context.go('/feed')),
                _NavItem(icon: Icons.explore_rounded, label: 'Explore', active: idx == 1, onTap: () => context.go('/explore')),
                _AddButton(onTap: () => context.go('/upload')),
                _NavItem(icon: Icons.live_tv_rounded,    label: 'Live',     active: idx == 3, onTap: () => context.go('/live')),
                _NavItem(icon: Icons.message_rounded, label: 'Messages', active: idx == 4, onTap: () => context.go('/messages')),
                _NavItemWithBadge(
                  icon: Icons.person_rounded, label: 'Profil',
                  active: idx == 4, badge: 0,
                  onTap: () => context.go('/profile'),
                  onLongPress: () => context.go('/notifications'),
                ),
              ],
            ),
          ),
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
    child: SizedBox(width: 64, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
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
    ])),
  );
}

class _NavItemWithBadge extends StatelessWidget {
  final IconData icon; final String label; final bool active;
  final int badge; final VoidCallback onTap; final VoidCallback? onLongPress;
  const _NavItemWithBadge({required this.icon, required this.label, required this.active, required this.badge, required this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    onLongPress: onLongPress,
    behavior: HitTestBehavior.opaque,
    child: SizedBox(width: 64, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Stack(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: active ? ZovaColors.primary.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: active ? ZovaColors.primary : ZovaColors.text3Dark, size: 24),
        ),
        if (badge > 0) Positioned(top: 2, right: 2, child: Container(
          width: 16, height: 16,
          decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
          child: Center(child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700))),
        )),
      ]),
      Text(label, style: TextStyle(fontSize: 10, color: active ? ZovaColors.primary : ZovaColors.text3Dark, fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
    ])),
  );
}

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 46, height: 32,
      decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))]),
      child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
    ),
  );
}
