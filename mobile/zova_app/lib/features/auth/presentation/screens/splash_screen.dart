import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_theme.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade, _scale, _progress;

  @override
  void initState() {
    super.initState();
    _ctrl     = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
    _fade     = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _ctrl, curve: const Interval(0.0, 0.4, curve: Curves.easeOut)));
    _scale    = Tween<double>(begin: 0.8, end: 1).animate(CurvedAnimation(parent: _ctrl, curve: const Interval(0.0, 0.5, curve: Curves.elasticOut)));
    _progress = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _ctrl, curve: const Interval(0.4, 1.0, curve: Curves.easeInOut)));
    _ctrl.forward();
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 2500));
    if (!mounted) return;
    final prefs     = await SharedPreferences.getInstance();
    final onboarded = prefs.getBool('onboarded') ?? false;
    if (!mounted) return;
    if (!onboarded) { context.go('/onboarding'); return; }
    context.go('/login');
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A0A0F), Color(0xFF12102A), Color(0xFF0A1A0F)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 2),
            AnimatedBuilder(animation: _ctrl, builder: (_, __) =>
              FadeTransition(opacity: _fade,
                child: ScaleTransition(scale: _scale,
                  child: Column(children: [
                    Container(
                      width: 88, height: 88,
                      decoration: BoxDecoration(
                        gradient: ZovaColors.gradientPrimary,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 40, offset: const Offset(0, 10))],
                      ),
                      child: const Center(child: Text('Z', style: TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Syne'))),
                    ),
                    const SizedBox(height: 20),
                    ShaderMask(
                      shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                      child: const Text('ZOVA', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -2, fontFamily: 'Syne')),
                    ),
                    const SizedBox(height: 8),
                    Text('Shop. Create. Connect.', style: TextStyle(fontSize: 14, color: ZovaColors.text2Dark, letterSpacing: 1.5)),
                  ]),
                ),
              ),
            ),
            const Spacer(flex: 2),
            AnimatedBuilder(animation: _progress, builder: (_, __) =>
              Padding(padding: const EdgeInsets.fromLTRB(80, 0, 80, 48),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: _progress.value,
                    backgroundColor: ZovaColors.bg4,
                    valueColor: const AlwaysStoppedAnimation(ZovaColors.primary),
                    minHeight: 2,
                  ),
                ),
              ),
            ),
          ],
        )),
      ),
    );
  }
}
