import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fade  = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.88, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _ctrl.forward();
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 850));
    if (!mounted) return;
    final user = ref.read(authStateProvider);
    if (user != null) {
      context.go('/feed');
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C1019),
      body: Stack(
        children: [
          // Halo décoratif néon
          Positioned(
            top: MediaQuery.of(context).size.height * 0.25,
            left: MediaQuery.of(context).size.width * 0.1,
            child: Container(
              width: MediaQuery.of(context).size.width * 0.8,
              height: MediaQuery.of(context).size.width * 0.8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    ZovaColors.primary.withOpacity(0.18),
                    ZovaColors.secondary.withOpacity(0.05),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: FadeTransition(
                opacity: _fade,
                child: ScaleTransition(
                  scale: _scale,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Spacer(flex: 3),

                        // Card Logo Chic (Style Amaze GO / Brand Mark International)
                        Container(
                          width: 108,
                          height: 108,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: [
                              BoxShadow(
                                color: ZovaColors.primary.withOpacity(0.35),
                                blurRadius: 40,
                                offset: const Offset(0, 12),
                              ),
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: CustomPaint(
                              size: const Size(56, 56),
                              painter: _ZovaLogoPainter(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 36),

                        // Citation / Tagline (Style Amaze GO!)
                        const Text(
                          'Découvrez, achetez et partagez des moments uniques en direct.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            height: 1.5,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Signature Marque International
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '— ',
                              style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                            ),
                            Text(
                              'ZOVA',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Syne',
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),

                        const Spacer(flex: 3),

                        // Indicateur discret
                        Container(
                          width: 36,
                          height: 3,
                          decoration: BoxDecoration(
                            color: ZovaColors.primary.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Logo Icon Painter Chic & International
class _ZovaLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Tracé Rouge / Rose Chic
    final paintRed = Paint()
      ..color = const Color(0xFFFF2A5F)
      ..strokeWidth = 6.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Tracé Bleu Neon Chic
    final paintBlue = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = 6.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Path Red
    final pathRed = Path()
      ..moveTo(w * 0.18, h * 0.80)
      ..lineTo(w * 0.82, h * 0.80)
      ..lineTo(w * 0.82, h * 0.35)
      ..lineTo(w * 0.40, h * 0.35)
      ..lineTo(w * 0.40, h * 0.58);

    // Path Blue
    final pathBlue = Path()
      ..moveTo(w * 0.32, h * 0.62)
      ..lineTo(w * 0.62, h * 0.62)
      ..lineTo(w * 0.62, h * 0.20);

    canvas.drawPath(pathRed, paintRed);
    canvas.drawPath(pathBlue, paintBlue);

    // Flèches néon stylisées
    final arrowPaint = Paint()
      ..color = const Color(0xFF2563EB)
      ..style = PaintingStyle.fill;

    final arrowPath = Path()
      ..moveTo(w * 0.62, h * 0.12)
      ..lineTo(w * 0.53, h * 0.24)
      ..lineTo(w * 0.71, h * 0.24)
      ..close();

    canvas.drawPath(arrowPath, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
