import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _navigateTo(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarded', true);
    if (mounted) context.go(path);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWide = size.width >= 800;

    return Scaffold(
      backgroundColor: const Color(0xFF070B11),
      body: Stack(
        children: [
          // ── Fond Décoratif Néon & Lumineux ──
          Positioned(
            top: -100, right: -80,
            child: Container(
              width: 380, height: 380,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [ZovaColors.primary.withOpacity(0.25), Colors.transparent],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -60, left: -60,
            child: Container(
              width: 320, height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [ZovaColors.accent.withOpacity(0.18), Colors.transparent],
                ),
              ),
            ),
          ),

          // ── Contenu Principal Ultra Moderne ──
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Container(
                      constraints: BoxConstraints(maxWidth: isWide ? 900 : 480),
                      child: isWide ? _buildDesktopLayout() : _buildMobileLayout(),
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

  Widget _buildMobileLayout() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 10),

        // Hero Card Visuelle avec Badges Interactifs
        _buildHeroVisualCard(),

        const SizedBox(height: 28),

        // Titre & Slogan
        _buildHeroHeader(),

        const SizedBox(height: 32),

        // Boutons d'Action Rapide (1 Page Directe)
        _buildActionButtons(),

        const SizedBox(height: 24),

        // Badges de Réputation Mondiale
        _buildTrustFooter(),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // Gauche : Hero Card Visuelle
        Expanded(
          flex: 5,
          child: _buildHeroVisualCard(),
        ),
        const SizedBox(width: 40),
        // Droite : Entête + Actions
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeroHeader(alignLeft: true),
              const SizedBox(height: 32),
              _buildActionButtons(),
              const SizedBox(height: 28),
              _buildTrustFooter(alignLeft: true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroVisualCard() {
    return Container(
      height: 300,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0E172A),
            Color(0xFF161332),
            Color(0xFF0B0E18),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: ZovaColors.primary.withOpacity(0.25),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.2),
              const Color(0xFF070B11).withOpacity(0.9),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Badge Brand
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.3)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('⚡ ZOVA v2.0', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
                ],
              ),
            ),

            const Spacer(),

            // Floating Features Chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildFeatureChip('🎬 Videos Live', const Color(0xFFFF3B5C)),
                _buildFeatureChip('👥 Co-Achat -35%', const Color(0xFFFFB300)),
                _buildFeatureChip('🔒 Séquestre QR', const Color(0xFF00E5A0)),
                _buildFeatureChip('🏦 Tontine 4x', const Color(0xFF7C4DFF)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildHeroHeader({bool alignLeft = false}) {
    return Column(
      crossAxisAlignment: alignLeft ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        // Brand Title
        ShaderMask(
          shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
          child: const Text(
            'ZOVA',
            style: TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              fontFamily: 'Syne',
              letterSpacing: -2,
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Main Motto
        Text(
          'Shop while you scroll 🌍',
          textAlign: alignLeft ? TextAlign.left : TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            fontFamily: 'Syne',
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),

        // Subtitle
        Text(
          'Rejoins la 1ère plateforme de Social Commerce, Live Streaming & Tontines en Afrique et dans le monde.',
          textAlign: alignLeft ? TextAlign.left : TextAlign.center,
          style: const TextStyle(color: ZovaColors.text3Dark, fontSize: 14, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Bouton 1 : Créer un compte (Accès direct)
        GestureDetector(
          onTap: () => _navigateTo('/register'),
          child: Container(
            height: 54,
            decoration: BoxDecoration(
              gradient: ZovaColors.gradientPrimary,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: ZovaColors.primary.withOpacity(0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Center(
              child: Text(
                'Créer un compte',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Bouton 2 : Se connecter
        GestureDetector(
          onTap: () => _navigateTo('/login'),
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF141A24),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: const Center(
              child: Text(
                'Déjà membre ? Se connecter',
                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Bouton 3 : Explorer en invité sans compte
        GestureDetector(
          onTap: () => _navigateTo('/feed'),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Explorer en mode invité ',
                style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14, fontWeight: FontWeight.w600),
              ),
              Icon(Icons.arrow_forward_rounded, color: ZovaColors.primary, size: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTrustFooter({bool alignLeft = false}) {
    return Column(
      crossAxisAlignment: alignLeft ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        const Divider(color: Colors.white10),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: alignLeft ? MainAxisAlignment.start : MainAxisAlignment.center,
          children: const [
            Icon(Icons.security_rounded, color: Color(0xFF00E5A0), size: 16),
            SizedBox(width: 6),
            Text(
              'Séquestre 100% Sécurisé • KYC Vérifié • Multi-Devises',
              style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ],
    );
  }
}
