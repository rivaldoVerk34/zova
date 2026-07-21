import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/oauth_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/api/zova_api.dart';


class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with TickerProviderStateMixin {
  final _usernameCtrl  = TextEditingController();
  final _emailCtrl     = TextEditingController();
  final _passwordCtrl  = TextEditingController();
  final _usernameFocus = FocusNode();
  final _emailFocus    = FocusNode();
  final _passwordFocus = FocusNode();

  bool    _loading       = false;
  bool    _googleLoading = false;
  bool    _showPwd       = false;
  String? _error;
  int     _step          = 0; // 0=info, 1=password

  late AnimationController _bgCtrl;
  late AnimationController _contentCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  double get _pwdStrength {
    final p = _passwordCtrl.text;
    if (p.isEmpty) return 0;
    double s = 0;
    if (p.length >= 8)                    s += 0.25;
    if (p.contains(RegExp(r'[A-Z]')))    s += 0.25;
    if (p.contains(RegExp(r'[0-9]')))    s += 0.25;
    if (p.contains(RegExp(r'[!@#\$%&]'))) s += 0.25;
    return s;
  }

  Color get _pwdColor {
    if (_pwdStrength <= 0.25) return ZovaColors.error;
    if (_pwdStrength <= 0.5)  return ZovaColors.warning;
    if (_pwdStrength <= 0.75) return const Color(0xFF00B4D8);
    return ZovaColors.success;
  }

  String get _pwdLabel {
    if (_pwdStrength <= 0.25) return 'Très faible';
    if (_pwdStrength <= 0.5)  return 'Faible';
    if (_pwdStrength <= 0.75) return 'Moyen';
    return 'Fort 💪';
  }

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat(reverse: true);
    _contentCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim  = CurvedAnimation(parent: _contentCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _contentCtrl, curve: Curves.easeOutCubic));
    _contentCtrl.forward();
    for (final f in [_usernameFocus, _emailFocus, _passwordFocus]) {
      f.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _contentCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _usernameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_usernameCtrl.text.trim().isEmpty || _emailCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) {
      _showError('Remplis tous les champs'); return;
    }
    if (!_emailCtrl.text.contains('@')) {
      _showError('Email invalide'); return;
    }
    if (_pwdStrength < 0.5) {
      _showError('Mot de passe trop faible — 8+ chars, 1 majuscule, 1 chiffre'); return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authStateProvider.notifier).register(
        _usernameCtrl.text.trim(),
        _emailCtrl.text.trim(),
        _passwordCtrl.text,
      );
      if (mounted) context.go('/otp', extra: _emailCtrl.text.trim());
    } catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _registerWithGoogle() async {
    setState(() { _googleLoading = true; _error = null; });
    try {
      final idToken = await OAuthService.signInWithGoogle();
      if (idToken == null) { setState(() => _googleLoading = false); return; }

      final result = await ref.read(zovaApiProvider).loginWithGoogle(idToken);

      const storage = FlutterSecureStorage();
      await storage.write(key: 'access_token',  value: result['accessToken'] as String);
      await storage.write(key: 'refresh_token', value: result['refreshToken'] as String? ?? '');

      await ref.read(authStateProvider.notifier).loadUser();
      if (mounted) context.go('/feed');
    } catch (e) {
      if (mounted) setState(() => _error = 'Google: ${e.toString().replaceAll('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }
  void _showError(String msg) {
    if (mounted) setState(() { _error = msg; _loading = false; });
    HapticFeedback.lightImpact();
  }

  void _showComingSoon(String p) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.info_outline_rounded, color: Colors.white, size: 16),
        const SizedBox(width: 8),
        Text('$p — Bientôt disponible !'),
      ]),
      backgroundColor: ZovaColors.bg3,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      resizeToAvoidBottomInset: true,
      body: Stack(children: [
        // Fond animé
        AnimatedBuilder(animation: _bgCtrl, builder: (_, __) {
          final t = _bgCtrl.value;
          return Stack(children: [
            Positioned(top: -100 + t * 50, left: -60 + t * 20,
              child: _glow(300, ZovaColors.secondary.withOpacity(0.14))),
            Positioned(bottom: 80 - t * 40, right: -80 + t * 30,
              child: _glow(250, ZovaColors.primary.withOpacity(0.12))),
          ]);
        }),

        // Grille
        Positioned.fill(child: CustomPaint(painter: _GridPainter())),

        // Contenu
        SafeArea(child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                // Header
                Row(children: [
                  GestureDetector(
                    onTap: () => context.go('/login'),
                    child: Container(width: 42, height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF131320),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ZovaColors.bg4.withOpacity(0.5)),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)),
                  ),
                  const Spacer(),
                  // Indicateur étapes
                  _buildStepIndicator(),
                ]),

                const SizedBox(height: 28),

                // Logo
                Center(child: Column(children: [
                  ShaderMask(
                    shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                    child: const Text('ZOVA', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800,
                      color: Colors.white, fontFamily: 'Syne', letterSpacing: -2)),
                  ),
                  const SizedBox(height: 4),
                  Text('Rejoins des millions de créateurs 🌍',
                    style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12, fontWeight: FontWeight.w500)),
                ])),

                const SizedBox(height: 28),

                // Titre
                Text('Créer un compte', style: const TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
                const SizedBox(height: 4),
                Text('Gratuit • Sécurisé • International',
                  style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),

                const SizedBox(height: 24),

                // Stats sociales
                _buildSocialProof(),

                const SizedBox(height: 24),

                // Champs
                _buildInputLabel('Nom d\'utilisateur'),
                const SizedBox(height: 8),
                _buildInput(
                  controller: _usernameCtrl, focusNode: _usernameFocus,
                  hint: '@tonnom', icon: Icons.alternate_email_rounded, next: _emailFocus,
                  prefix: '@',
                ),

                const SizedBox(height: 16),

                _buildInputLabel('Adresse email'),
                const SizedBox(height: 8),
                _buildInput(
                  controller: _emailCtrl, focusNode: _emailFocus,
                  hint: 'nom@email.com', icon: Icons.email_outlined,
                  keyboard: TextInputType.emailAddress, next: _passwordFocus,
                ),

                const SizedBox(height: 16),

                _buildInputLabel('Mot de passe'),
                const SizedBox(height: 8),
                _buildInput(
                  controller: _passwordCtrl, focusNode: _passwordFocus,
                  hint: '8+ caractères', icon: Icons.lock_outline_rounded,
                  obscure: !_showPwd,
                  onChanged: (_) => setState(() {}),
                  onSubmit: (_) => _register(),
                  suffix: GestureDetector(
                    onTap: () => setState(() => _showPwd = !_showPwd),
                    child: Padding(padding: const EdgeInsets.all(14),
                      child: Icon(_showPwd ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: ZovaColors.text3Dark, size: 20)),
                  ),
                ),

                // Force mot de passe
                if (_passwordCtrl.text.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _buildPasswordStrength(),
                ],

                // Erreur
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  _buildError(_error!),
                ],

                const SizedBox(height: 24),

                // Bouton créer
                _buildPrimaryButton(
                  label: 'Créer mon compte 🚀',
                  loading: _loading,
                  onTap: _loading ? null : _register,
                ),

                const SizedBox(height: 16),

                // CGU
                Center(child: Text.rich(TextSpan(
                  text: 'En créant un compte, tu acceptes nos ',
                  style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11, height: 1.5),
                  children: [
                    TextSpan(text: 'CGU', style: const TextStyle(color: ZovaColors.primary, fontWeight: FontWeight.w600)),
                    TextSpan(text: ' et notre '),
                    TextSpan(text: 'Politique de confidentialité', style: const TextStyle(color: ZovaColors.primary, fontWeight: FontWeight.w600)),
                  ],
                ))),

                const SizedBox(height: 24),

                _buildDivider('ou s\'inscrire avec'),

                const SizedBox(height: 20),

                // Google
                _buildGoogleButton(),

                const SizedBox(height: 12),

                Row(children: [
                  Expanded(child: _buildSocialButton(
                    label: 'Facebook', icon: Icons.facebook_rounded,
                    color: const Color(0xFF1877F2),
                    onTap: () => _showComingSoon('Facebook'),
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _buildSocialButton(
                    label: 'Apple', icon: Icons.apple_rounded,
                    color: Colors.white,
                    onTap: () => _showComingSoon('Apple'),
                  )),
                ]),

                const SizedBox(height: 28),

                Center(child: GestureDetector(
                  onTap: () => context.go('/login'),
                  child: RichText(text: TextSpan(
                    text: 'Déjà un compte ? ',
                    style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14),
                    children: const [TextSpan(
                      text: 'Se connecter',
                      style: TextStyle(color: ZovaColors.primary, fontWeight: FontWeight.w700),
                    )],
                  )),
                )),

                const SizedBox(height: 16),

                Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.verified_user_outlined, color: ZovaColors.text3Dark, size: 12),
                  const SizedBox(width: 5),
                  Text('Données chiffrées & sécurisées',
                    style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
                ])),

                const SizedBox(height: 24),
              ]),
            ),
          ),
        )),
      ]),
    );
  }

  Widget _glow(double size, Color color) => Container(width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle,
      gradient: RadialGradient(colors: [color, Colors.transparent])));

  Widget _buildStepIndicator() => Row(children: [
    _stepDot(true),
    Container(width: 20, height: 2, color: ZovaColors.primary.withOpacity(0.3)),
    _stepDot(false),
  ]);

  Widget _stepDot(bool active) => Container(
    width: active ? 20 : 8, height: 8,
    decoration: BoxDecoration(
      color: active ? ZovaColors.primary : ZovaColors.bg4,
      borderRadius: BorderRadius.circular(4),
    ),
  );

  Widget _buildSocialProof() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFF131320),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: ZovaColors.bg4.withOpacity(0.5)),
    ),
    child: Row(children: [
      // Avatars
      SizedBox(width: 80, height: 28, child: Stack(children: [
        for (int i = 0; i < 4; i++)
          Positioned(left: i * 18.0, child: Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [
                [ZovaColors.primary, ZovaColors.secondary],
                [ZovaColors.secondary, ZovaColors.accent],
                [ZovaColors.accent, ZovaColors.primary],
                [ZovaColors.gold, ZovaColors.secondary],
              ][i]),
              border: Border.all(color: const Color(0xFF06060E), width: 2),
            ),
            child: Center(child: Text(['V','A','K','M'][i],
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700))),
          )),
      ])),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('50M+ créateurs & acheteurs',
          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        Text('Rejoins la communauté mondiale',
          style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
      ])),
      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ZovaColors.success.withOpacity(0.3))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 6, height: 6,
            decoration: const BoxDecoration(color: ZovaColors.success, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          const Text('Live', style: TextStyle(color: ZovaColors.success, fontSize: 10, fontWeight: FontWeight.w600)),
        ])),
    ]),
  );

  Widget _buildInputLabel(String t) => Text(t, style: const TextStyle(
    color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600));

  Widget _buildInput({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffix,
    String? prefix,
    TextInputType? keyboard,
    FocusNode? next,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmit,
  }) {
    final focused = focusNode.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: focused ? [BoxShadow(
          color: ZovaColors.primary.withOpacity(0.2),
          blurRadius: 16, offset: const Offset(0, 4))] : [],
      ),
      child: TextField(
        controller: controller, focusNode: focusNode,
        obscureText: obscure, keyboardType: keyboard, onChanged: onChanged,
        textInputAction: next != null ? TextInputAction.next : TextInputAction.done,
        onSubmitted: onSubmit ?? (next != null ? (_) => next.requestFocus() : null),
        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
          filled: true,
          fillColor: focused ? const Color(0xFF18182A) : const Color(0xFF131320),
          prefixIcon: Icon(icon, color: focused ? ZovaColors.primary : ZovaColors.text3Dark, size: 20),
          suffixIcon: suffix,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: ZovaColors.bg4.withOpacity(0.5))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: ZovaColors.bg4.withOpacity(0.5))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        ),
      ),
    );
  }

  Widget _buildPasswordStrength() => Column(children: [
    Row(children: [
      Expanded(child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: _pwdStrength, minHeight: 5,
          backgroundColor: ZovaColors.bg4,
          valueColor: AlwaysStoppedAnimation(_pwdColor),
        ),
      )),
      const SizedBox(width: 10),
      Text(_pwdLabel, style: TextStyle(color: _pwdColor, fontSize: 11, fontWeight: FontWeight.w600)),
    ]),
    const SizedBox(height: 6),
    Row(children: [
      _pwdCheck('8+ chars',    _passwordCtrl.text.length >= 8),
      const SizedBox(width: 8),
      _pwdCheck('Majuscule',   _passwordCtrl.text.contains(RegExp(r'[A-Z]'))),
      const SizedBox(width: 8),
      _pwdCheck('Chiffre',     _passwordCtrl.text.contains(RegExp(r'[0-9]'))),
    ]),
  ]);

  Widget _pwdCheck(String label, bool ok) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(ok ? Icons.check_circle_rounded : Icons.circle_outlined,
      color: ok ? ZovaColors.success : ZovaColors.text3Dark, size: 12),
    const SizedBox(width: 3),
    Text(label, style: TextStyle(
      color: ok ? ZovaColors.success : ZovaColors.text3Dark, fontSize: 10)),
  ]);

  Widget _buildError(String msg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: ZovaColors.error.withOpacity(0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: ZovaColors.error.withOpacity(0.25)),
    ),
    child: Row(children: [
      Container(padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: ZovaColors.error.withOpacity(0.15), shape: BoxShape.circle),
        child: const Icon(Icons.error_outline_rounded, color: ZovaColors.error, size: 14)),
      const SizedBox(width: 10),
      Expanded(child: Text(msg, style: const TextStyle(color: ZovaColors.error, fontSize: 13, height: 1.4))),
    ]),
  );

  Widget _buildPrimaryButton({required String label, bool loading = false, VoidCallback? onTap}) =>
    GestureDetector(onTap: onTap, child: AnimatedContainer(
      duration: const Duration(milliseconds: 200), height: 56,
      decoration: BoxDecoration(
        gradient: onTap != null ? const LinearGradient(
          colors: [ZovaColors.primary, Color(0xFFBB2D8F)],
          begin: Alignment.centerLeft, end: Alignment.centerRight,
        ) : const LinearGradient(colors: [Color(0xFF333344), Color(0xFF333344)]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: onTap != null ? [
          BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8)),
        ] : [],
      ),
      child: Center(child: loading
        ? const SizedBox(width: 22, height: 22,
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
        : Text(label, style: const TextStyle(color: Colors.white, fontSize: 16,
            fontWeight: FontWeight.w700, letterSpacing: 0.3))),
    ));

  Widget _buildDivider(String label) => Row(children: [
    Expanded(child: Container(height: 1, decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [Colors.transparent, ZovaColors.bg4])))),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Text(label, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12))),
    Expanded(child: Container(height: 1, decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [ZovaColors.bg4, Colors.transparent])))),
  ]);

  Widget _buildGoogleButton() => GestureDetector(
    onTap: _googleLoading ? null : _registerWithGoogle,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200), height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Center(child: _googleLoading
        ? const SizedBox(width: 22, height: 22,
            child: CircularProgressIndicator(color: Color(0xFF4285F4), strokeWidth: 2))
        : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('G', style: TextStyle(color: Color(0xFF4285F4), fontSize: 20,
              fontWeight: FontWeight.w800, fontFamily: 'Syne')),
            SizedBox(width: 12),
            Text('S\'inscrire avec Google', style: TextStyle(color: Color(0xFF1F1F1F),
              fontSize: 15, fontWeight: FontWeight.w600)),
          ])),
    ),
  );

  Widget _buildSocialButton({
    required String label, required IconData icon,
    required Color color, required VoidCallback onTap,
  }) => GestureDetector(onTap: onTap, child: Container(height: 52,
    decoration: BoxDecoration(color: const Color(0xFF131320),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: ZovaColors.bg4.withOpacity(0.5))),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: 8),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
    ])));
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF7B4DFF).withOpacity(0.035)
      ..strokeWidth = 1;
    const spacing = 40.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }
  @override bool shouldRepaint(_) => false;
}