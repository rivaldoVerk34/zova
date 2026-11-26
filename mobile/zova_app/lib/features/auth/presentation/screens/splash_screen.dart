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
    with TickerProviderStateMixin {
  late AnimationController _ctrl;
  late AnimationController _ringCtrl;
  late Animation<double> _fade;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _ringCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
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
    _ringCtrl.dispose();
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

                        // Anneau Holographique Rotatif 22e Siècle + Logo
                        SizedBox(
                          width: 136,
                          height: 136,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              RotationTransition(
                                turns: _ringCtrl,
                                child: CustomPaint(
                                  size: const Size(136, 136),
                                  painter: _HolographicRingPainter(),
                                ),
                              ),
                              Container(
                                width: 104,
                                height: 104,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF101626),
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: const Color(0xFF00FFD1).withOpacity(0.35),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF00FFD1).withOpacity(0.28),
                                      blurRadius: 32,
                                      spreadRadius: 2,
                                    ),
                                    BoxShadow(
                                      color: const Color(0xFF7C3AED).withOpacity(0.25),
                                      blurRadius: 24,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: CustomPaint(
                                    size: const Size(54, 54),
                                    painter: _ZovaLogoPainter(),
                                  ),
                                ),
                              ),
                            ],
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

class _HolographicRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    final paint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0xFF00FFD1),
          Color(0xFF7C3AED),
          Color(0xFFFF2A85),
          Color(0xFF00FFD1),
        ],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, 4.7, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
