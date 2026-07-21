import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final _ctrl = PageController();
  int _page   = 0;
  late AnimationController _bgCtrl;
  late AnimationController _contentCtrl;
  late Animation<double> _contentFade;
  late Animation<Offset> _contentSlide;

  final _pages = [
    _PageData(
      gradient: [const Color(0xFF0A0015), const Color(0xFF1a0533), const Color(0xFF0d1a2e)],
      accentColor: ZovaColors.primary,
      icon: '🎬',
      tag: 'SOCIAL COMMERCE',
      title: 'Shop while\nyou scroll',
      desc: 'Découvre et achète des produits directement dans ton flux vidéo. Shopping reinventé.',
      features: ['Vidéos shoppables', 'Paiement en 1 tap', '50+ devises'],
    ),
    _PageData(
      gradient: [const Color(0xFF0A0010), const Color(0xFF2a0d1a), const Color(0xFF1a0533)],
      accentColor: const Color(0xFFFF4D8D),
      icon: '🔴',
      tag: 'LIVE SHOPPING',
      title: 'Achète en\ndirect live',
      desc: 'Rejoins des créateurs en live et commande pendant la présentation. Exclusivités garanties.',
      features: ['Lives en temps réel', 'Offres exclusives', 'Chat interactif'],
    ),
    _PageData(
      gradient: [const Color(0xFF00100A), const Color(0xFF0d2a1a), const Color(0xFF1a1a0d)],
      accentColor: ZovaColors.accent,
      icon: '💎',
      tag: 'CRÉATEUR',
      title: 'Monétise\nton contenu',
      desc: 'Crée, vends et gagne. ZOVA te donne tous les outils pour vivre de ta passion.',
      features: ['Dashboard créateur', 'Analytics avancés', 'Paiements rapides'],
    ),
    _PageData(
      gradient: [const Color(0xFF0A0800), const Color(0xFF1a1205), const Color(0xFF2d1a05)],
      accentColor: ZovaColors.gold,
      icon: '🌍',
      tag: 'INTERNATIONAL',
      title: 'Le monde\nte regarde',
      desc: 'ZOVA est présent dans 50+ pays. Touche une audience mondiale depuis ton téléphone.',
      features: ['50+ pays', 'Multi-langues', 'Livraison mondiale'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _bgCtrl      = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _contentCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _contentFade  = CurvedAnimation(parent: _contentCtrl, curve: Curves.easeOut);
    _contentSlide = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _contentCtrl, curve: Curves.easeOutCubic));
    _contentCtrl.forward();
  }

  @override
  void dispose() { _bgCtrl.dispose(); _contentCtrl.dispose(); super.dispose(); }

  void _nextPage() {
    if (_page < _pages.length - 1) {
      _contentCtrl.reverse().then((_) {
        _ctrl.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOutCubic);
        _contentCtrl.forward();
      });
    } else {
      _done();
    }
  }

  void _prevPage() {
    if (_page > 0) {
      _contentCtrl.reverse().then((_) {
        _ctrl.previousPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOutCubic);
        _contentCtrl.forward();
      });
    }
  }

  Future<void> _done() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarded', true);
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final p = _pages[_page];
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: p.gradient,
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
        ),
        child: Stack(children: [
          // Cercles décoratifs animés
          AnimatedPositioned(
            duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic,
            top: -size.height * 0.15 + _page * 20.0,
            right: -size.width * 0.2 + _page * 10.0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              width: size.width * 0.8, height: size.width * 0.8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [p.accentColor.withOpacity(0.2), Colors.transparent]),
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic,
            bottom: -size.height * 0.1 - _page * 15.0,
            left: -size.width * 0.25 + _page * 8.0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              width: size.width * 0.6, height: size.width * 0.6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [p.accentColor.withOpacity(0.15), Colors.transparent]),
              ),
            ),
          ),

          // Grille de points décorative
          Positioned.fill(child: CustomPaint(painter: _DotGridPainter(p.accentColor.withOpacity(0.05)))),

          // PageView (pour le swipe)
          PageView.builder(
            controller: _ctrl,
            itemCount: _pages.length,
            onPageChanged: (i) { setState(() => _page = i); _contentCtrl.forward(from: 0); },
            itemBuilder: (_, __) => const SizedBox.expand(),
          ),

          // Contenu principal
          SafeArea(child: Column(children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(children: [
                // Logo ZOVA
                ShaderMask(
                  shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                  child: const Text('ZOVA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800,
                    color: Colors.white, fontFamily: 'Syne', letterSpacing: -1)),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _done,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: const Text('Passer', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                  ),
                ),
              ]),
            ),

            // Contenu animé
            Expanded(child: FadeTransition(
              opacity: _contentFade,
              child: SlideTransition(
                position: _contentSlide,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                    // Emoji principal avec halo
                    Stack(alignment: Alignment.center, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 600),
                        width: 140, height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [p.accentColor.withOpacity(0.3), Colors.transparent]),
                        ),
                      ),
                      Container(
                        width: 110, height: 110,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.15), width: 1.5),
                        ),
                        child: Center(child: Text(p.icon, style: const TextStyle(fontSize: 52))),
                      ),
                    ]),

                    const SizedBox(height: 28),

                    // Tag
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: p.accentColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.accentColor.withOpacity(0.4)),
                      ),
                      child: Text(p.tag, style: TextStyle(color: p.accentColor, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2)),
                    ),

                    const SizedBox(height: 20),

                    // Titre
                    Text(p.title, textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: Colors.white,
                        fontFamily: 'Syne', height: 1.05, letterSpacing: -1.5)),

                    const SizedBox(height: 16),

                    // Description
                    Text(p.desc, textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: Colors.white.withOpacity(0.65), height: 1.6)),

                    const SizedBox(height: 28),

                    // Features chips
                    Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center,
                      children: p.features.map((f) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withOpacity(0.15)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.check_circle_rounded, color: p.accentColor, size: 14),
                          const SizedBox(width: 6),
                          Text(f, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
                        ]),
                      )).toList(),
                    ),
                  ]),
                ),
              ),
            )),

            // Bottom controls
            Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, MediaQuery.of(context).padding.bottom + 24),
              child: Column(children: [
                // Progress dots
                Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(_pages.length, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 28 : 8, height: 8,
                    decoration: BoxDecoration(
                      color: active ? p.accentColor : Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                })),

                const SizedBox(height: 24),

                // Boutons
                Row(children: [
                  if (_page > 0) ...[
                    GestureDetector(
                      onTap: _prevPage,
                      child: Container(
                        width: 52, height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.2)),
                        ),
                        child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: GestureDetector(
                      onTap: _nextPage,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 52,
                        decoration: BoxDecoration(
                          color: p.accentColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: p.accentColor.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))],
                        ),
                        child: Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(
                            _page < _pages.length - 1 ? 'Continuer' : 'Commencer',
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            _page < _pages.length - 1 ? Icons.arrow_forward_rounded : Icons.rocket_launch_rounded,
                            color: Colors.white, size: 18,
                          ),
                        ])),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
          ])),
        ]),
      ),
    );
  }
}

class _PageData {
  final List<Color> gradient;
  final Color accentColor;
  final String icon, tag, title, desc;
  final List<String> features;
  const _PageData({required this.gradient, required this.accentColor, required this.icon,
    required this.tag, required this.title, required this.desc, required this.features});
}

class _DotGridPainter extends CustomPainter {
  final Color color;
  const _DotGridPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..style = PaintingStyle.fill;
    const spacing = 32.0;
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
