import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../widgets/google_button_web.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/services/oauth_service.dart';
import '../../../../core/services/facebook_oauth_service.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with TickerProviderStateMixin {
  final _identifierCtrl  = TextEditingController();
  final _passwordCtrl    = TextEditingController();
  final _identifierFocus = FocusNode();
  final _passwordFocus   = FocusNode();

  bool    _loading       = false;
  bool    _googleLoading = false;
  bool    _showPwd       = false;
  String? _error;

  late AnimationController _animCtrl;
  late AnimationController _floatCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;
  late Animation<double>   _floatAnim;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _animCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _floatCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _floatAnim = Tween<double>(begin: -8, end: 8)
        .animate(CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));
    _animCtrl.forward();
    _identifierFocus.addListener(() => setState(() {}));
    _passwordFocus.addListener(() => setState(() {}));
    if (kIsWeb) _setupWebGoogleSignIn();
  }

  void _setupWebGoogleSignIn() {
    // Ancien flux retiré : il passait par google_sign_in_web (onCurrentUserChanged),
    // dont la conversion interne de compte plantait avec une erreur de type int/String.
    // Le nouveau flux (_onWebGoogleCredential) parle directement à Google Identity Services
    // et reçoit le JWT credential sans repasser par cette couche buguée.
  }

  Future<void> _onWebGoogleCredential(String idToken) async {
    if (!mounted) return;
    setState(() { _googleLoading = true; _error = null; });
    try {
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

  @override
  void dispose() {
    _animCtrl.dispose(); _floatCtrl.dispose();
    _identifierCtrl.dispose(); _passwordCtrl.dispose();
    _identifierFocus.dispose(); _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_identifierCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) {
      setState(() => _error = 'Remplis tous les champs');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authStateProvider.notifier).login(_identifierCtrl.text.trim(), _passwordCtrl.text);
      if (mounted) context.go('/feed');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginWithGoogleAndroid() async {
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

  Future<void> _loginWithFacebook() async {
    setState(() { _googleLoading = true; _error = null; });
    try {
      final token = await FacebookOAuthService.signIn(context);
      if (token == null) { setState(() => _googleLoading = false); return; }
      final result = await ref.read(zovaApiProvider).loginWithFacebook(token);
      const storage = FlutterSecureStorage();
      await storage.write(key: 'access_token',  value: result['accessToken'] as String);
      await storage.write(key: 'refresh_token', value: result['refreshToken'] as String? ?? '');
      await ref.read(authStateProvider.notifier).loadUser();
      if (mounted) context.go('/feed');
    } catch (e) {
      if (mounted) setState(() => _error = 'Facebook: ${e.toString().replaceAll("Exception: ", "")}');
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: Stack(children: [
        // Fond décoratif animé
        AnimatedBuilder(animation: _floatAnim, builder: (_, __) => Stack(children: [
          Positioned(
            top: -100 + _floatAnim.value, right: -60,
            child: Container(width: 300, height: 300, decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [ZovaColors.primary.withOpacity(0.18), Colors.transparent]),
            ))),
          Positioned(
            bottom: -80 - _floatAnim.value, left: -50,
            child: Container(width: 260, height: 260, decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [ZovaColors.secondary.withOpacity(0.12), Colors.transparent]),
            ))),
          Positioned(
            top: size.height * 0.4 + _floatAnim.value * 0.5, right: -40,
            child: Container(width: 160, height: 160, decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [ZovaColors.accent.withOpacity(0.08), Colors.transparent]),
            ))),
        ])),

        // Grille de points
        Positioned.fill(child: CustomPaint(painter: _DotPainter())),

        // Contenu principal
        SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SlideTransition(
              position: _slideAnim,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SizedBox(height: 40),

                  // Logo + tagline
                  Center(child: Column(children: [
                    // Logo ZOVA avec effet glassmorphism
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: ShaderMask(
                        shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                        child: const Text('ZOVA', style: TextStyle(fontSize: 44, fontWeight: FontWeight.w800,
                          color: Colors.white, fontFamily: 'Syne', letterSpacing: -2)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: ZovaColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: ZovaColors.primary.withOpacity(0.3)),
                      ),
                      child: const Text('Shop while you scroll 🌍',
                        style: TextStyle(color: ZovaColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ])),

                  const SizedBox(height: 44),

                  // Titre
                  const Text('Connexion', style: TextStyle(color: Colors.white, fontSize: 26,
                    fontWeight: FontWeight.w800, fontFamily: 'Syne', letterSpacing: -0.5)),
                  const SizedBox(height: 4),
                  Text('Content de te revoir 👋', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 14)),

                  const SizedBox(height: 28),

                  // Email field
                  _buildField(
                    controller: _identifierCtrl, focusNode: _identifierFocus,
                    label: 'Email ou téléphone', hint: 'exemple@email.com',
                    icon: Icons.alternate_email_rounded,
                    keyboard: TextInputType.emailAddress, next: _passwordFocus,
                  ),

                  const SizedBox(height: 14),

                  // Password field
                  _buildField(
                    controller: _passwordCtrl, focusNode: _passwordFocus,
                    label: 'Mot de passe', hint: '••••••••',
                    icon: Icons.lock_outline_rounded,
                    obscure: !_showPwd,
                    onSubmit: (_) => _login(),
                    suffix: GestureDetector(
                      onTap: () => setState(() => _showPwd = !_showPwd),
                      child: Padding(padding: const EdgeInsets.all(12),
                        child: Icon(_showPwd ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: ZovaColors.text3Dark, size: 20)),
                    ),
                  ),

                  // Mot de passe oublié
                  Align(alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => context.go('/forgot-password'),
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 4)),
                      child: Text('Mot de passe oublié ?',
                        style: TextStyle(color: ZovaColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
                    )),

                  // Erreur
                  if (_error != null) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ZovaColors.error.withOpacity(0.1), borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ZovaColors.error.withOpacity(0.3)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.error_outline_rounded, color: ZovaColors.error, size: 16),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13))),
                      ]),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Bouton connexion
                  GestureDetector(
                    onTap: _loading ? null : _login,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200), height: 54,
                      decoration: BoxDecoration(
                        gradient: _loading ? const LinearGradient(colors: [Colors.grey, Colors.grey]) : ZovaColors.gradientPrimary,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: _loading ? [] : [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 8))],
                      ),
                      child: Center(child: _loading
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Se connecter', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700))),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Divider
                  Row(children: [
                    Expanded(child: Container(height: 1, color: Colors.white.withOpacity(0.08))),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text('ou continuer avec', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12))),
                    Expanded(child: Container(height: 1, color: Colors.white.withOpacity(0.08))),
                  ]),

                  const SizedBox(height: 20),

                  // Google button
                  _buildGoogleButton(),

                  const SizedBox(height: 12),

                  // Facebook + Apple
                  Row(children: [
                    Expanded(child: _buildSocialBtn(
                      label: 'Facebook', emoji: '📘', color: const Color(0xFF1877F2),
                      onTap: _loginWithFacebook,
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: _buildSocialBtn(
                      label: 'Apple', emoji: '🍎', color: Colors.white,
                      onTap: () => _showComingSoon('Apple'),
                    )),
                  ]),

                  const SizedBox(height: 32),

                  // S'inscrire
                  Center(child: GestureDetector(
                    onTap: () => context.go('/register'),
                    child: RichText(text: TextSpan(
                      text: 'Pas encore de compte ? ',
                      style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14),
                      children: const [TextSpan(text: 'Créer un compte',
                        style: TextStyle(color: ZovaColors.primary, fontWeight: FontWeight.w700))],
                    )),
                  )),

                  const SizedBox(height: 24),

                  // Terms
                  Center(child: Text('En continuant, tu acceptes nos Conditions d\'utilisation\net notre Politique de confidentialité.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11, height: 1.5))),

                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label, required String hint, required IconData icon,
    bool obscure = false, Widget? suffix,
    TextInputType? keyboard, FocusNode? next, ValueChanged<String>? onSubmit,
  }) {
    final focused = focusNode.hasFocus;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: focused ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 4))] : [],
        ),
        child: TextField(
          controller: controller, focusNode: focusNode,
          obscureText: obscure, keyboardType: keyboard,
          textInputAction: next != null ? TextInputAction.next : TextInputAction.done,
          onSubmitted: onSubmit ?? (next != null ? (_) => next.requestFocus() : null),
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint, hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
            filled: true, fillColor: focused ? const Color(0xFF14141E) : const Color(0xFF0E0E18),
            prefixIcon: Icon(icon, color: focused ? ZovaColors.primary : ZovaColors.text3Dark, size: 20),
            suffixIcon: suffix,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF1e1e2e))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          onTap: () => setState(() {}),
        ),
      ),
    ]);
  }

  Widget _buildGoogleButton() {
    if (kIsWeb) {
      return SizedBox(
        height: 54,
        child: Center(child: _googleLoading
          ? const CircularProgressIndicator(color: Color(0xFF4285F4))
          : buildGoogleWebButton(onCredential: _onWebGoogleCredential)),
      );
    }
    return GestureDetector(
      onTap: _googleLoading ? null : _loginWithGoogleAndroid,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Center(child: _googleLoading
          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Color(0xFF4285F4), strokeWidth: 2))
          : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('G', style: TextStyle(color: Color(0xFF4285F4), fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
              SizedBox(width: 12),
              Text('Continuer avec Google', style: TextStyle(color: Color(0xFF1F1F1F), fontSize: 15, fontWeight: FontWeight.w600)),
            ])),
      ),
    );
  }

  Widget _buildSocialBtn({required String label, required String emoji, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFF0E0E18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1e1e2e)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  void _showComingSoon(String p) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text('$p — Bientôt disponible !'),
    backgroundColor: ZovaColors.bg3, behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ));
}

class _DotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.03)..style = PaintingStyle.fill;
    const spacing = 40.0;
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.5, paint);
      }
    }
  }
  @override bool shouldRepaint(_) => false;
}
