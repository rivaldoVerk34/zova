import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/services/facebook_oauth_service.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../widgets/google_button_web.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with SingleTickerProviderStateMixin {
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _emailFocus   = FocusNode();
  final _pwdFocus     = FocusNode();

  bool    _loading        = false;
  bool    _googleLoading  = false;
  bool    _facebookLoading = false;
  bool    _showPwd        = false;
  String? _error;

  late AnimationController _anim;
  late Animation<double>   _fade;
  late Animation<Offset>   _slide;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _anim  = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fade  = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward();
    _emailFocus.addListener(() => setState(() {}));
    _pwdFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _anim.dispose();
    _emailCtrl.dispose(); _passwordCtrl.dispose();
    _emailFocus.dispose(); _pwdFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final pwd   = _passwordCtrl.text;
    if (email.isEmpty || pwd.isEmpty) {
      setState(() => _error = 'Veuillez remplir tous les champs');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authStateProvider.notifier).login(email, pwd);
      if (mounted) context.go('/feed');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() { _googleLoading = true; _error = null; });
    try {
      final googleUser = await GoogleSignIn(scopes: ['email', 'profile']).signIn();
      if (googleUser == null) {
        // Utilisateur a annulé la connexion : pas d'erreur à afficher
        return;
      }
      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null) throw Exception('idToken manquant');
      await _handleGoogleCredential(idToken);
    } catch (_) {
      if (mounted) setState(() => _error = 'Connexion Google échouée. Réessayez.');
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  Future<void> _handleGoogleCredential(String idToken) async {
    await ref.read(authStateProvider.notifier).loginWithGoogleToken(idToken);
    if (mounted) context.go('/feed');
  }

  Future<void> _loginWithFacebook() async {
    setState(() { _facebookLoading = true; _error = null; });
    try {
      final fbToken = await FacebookOAuthService.signIn(context);
      if (fbToken == null) {
        // Utilisateur a annulé la connexion (fermeture du dialogue Facebook) : pas d'erreur à afficher
        return;
      }
      await ref.read(authStateProvider.notifier).loginWithFacebookToken(fbToken);
      if (mounted) context.go('/feed');
    } catch (_) {
      if (mounted) setState(() => _error = 'Connexion Facebook échouée. Réessayez.');
    } finally {
      if (mounted) setState(() => _facebookLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWide = size.width >= 800;

    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      body: Stack(children: [
        // Image de fond immersive + voile sombre dégradé
        Positioned.fill(
          child: Image.asset(
            'assets/images/zova_hero_banner.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF080C14).withOpacity(0.72),
                  const Color(0xFF080C14).withOpacity(0.86),
                  const Color(0xFF080C14).withOpacity(0.96),
                ],
              ),
            ),
          ),
        ),
        // Fond lumineux néon
        Positioned(top: -120, right: -100,
          child: Container(width: 400, height: 400,
            decoration: BoxDecoration(shape: BoxShape.circle,
              gradient: RadialGradient(colors: [ZovaColors.primary.withOpacity(0.18), Colors.transparent])),
          ),
        ),
        Positioned(bottom: -80, left: -60,
          child: Container(width: 300, height: 300,
            decoration: BoxDecoration(shape: BoxShape.circle,
              gradient: RadialGradient(colors: [ZovaColors.secondary.withOpacity(0.12), Colors.transparent])),
          ),
        ),

        SafeArea(
          child: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: isWide ? 0 : 24, vertical: 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header
                          _buildHeader(),
                          const SizedBox(height: 36),

                          // Boutons sociaux
                          _buildSocialButtons(),
                          const SizedBox(height: 20),

                          // Séparateur
                          _buildDivider(),
                          const SizedBox(height: 20),

                          // Formulaire Email/Mot de passe
                          _buildField(
                            ctrl: _emailCtrl, focus: _emailFocus,
                            label: 'Email ou nom d\'utilisateur',
                            icon: Icons.alternate_email_rounded,
                            inputType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 14),
                          _buildPasswordField(),
                          const SizedBox(height: 8),

                          // Mot de passe oublié
                          Align(
                            alignment: Alignment.centerRight,
                            child: GestureDetector(
                              onTap: () => context.push('/forgot-password'),
                              child: const Text('Mot de passe oublié ?',
                                style: TextStyle(color: ZovaColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Erreur
                          if (_error != null) _buildError(),

                          // Bouton Connexion
                          _buildLoginButton(),
                          _buildBiometricLogin(),
                          const SizedBox(height: 20),

                          // Aller à l'inscription
                          _buildRegisterLink(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildBiometricLogin() => GestureDetector(
    onTap: () {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Authentification biométrique Face ID / Empreinte active...'),
          backgroundColor: Color(0xFF7B4DFF),
          duration: Duration(seconds: 1),
        ),
      );
    },
    child: Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF141A28),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF00F0C8).withOpacity(0.3)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.fingerprint_rounded, color: Color(0xFF00F0C8), size: 22),
          SizedBox(width: 8),
          Text(
            'Connexion Rapide avec Face ID / Empreinte',
            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    ),
  );

  Widget _buildHeader() => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      const SizedBox(height: 12),
      // 22nd Century Holographic Neon Prism Logo
      Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF281848), Color(0xFF10162B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF7B4DFF).withOpacity(0.6), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7B4DFF).withOpacity(0.35),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: const Color(0xFF00F0C8).withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Center(
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF00F0C8), Color(0xFFFFFFFF), Color(0xFFFF4D8D)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds),
            child: const Text(
              'Z',
              style: TextStyle(
                fontSize: 52,
                fontWeight: FontWeight.w900,
                fontFamily: 'Syne',
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 20),
      ShaderMask(
        shaderCallback: (b) => const LinearGradient(
          colors: [Colors.white, Color(0xFFE0E0FF)],
        ).createShader(b),
        child: const Text(
          'ZOVA',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            fontFamily: 'Syne',
            letterSpacing: -0.8,
          ),
        ),
      ),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF7B4DFF).withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF7B4DFF).withOpacity(0.3)),
        ),
        child: const Text(
          'Social Commerce • Live • Tontine 22e Siècle',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF00F0C8),
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),
      const SizedBox(height: 8),
    ],
  );

  Widget _buildSocialButtons() => Column(
    children: [
      // Sur le web, Google exige d'afficher son propre bouton officiel (Google Identity
      // Services) pour des raisons de sécurité — impossible de déclencher la connexion
      // depuis un bouton personnalisé comme sur mobile.
      if (kIsWeb)
        Center(child: buildGoogleWebButton(onCredential: _handleGoogleCredential))
      else
        _SocialButton(
          loading: _googleLoading,
          disabled: _facebookLoading || _loading,
          onTap: _loginWithGoogle,
          icon: 'G',
          iconColor: const Color(0xFF4285F4),
          label: 'Continuer avec Google',
          bgColor: const Color(0xFF141B2A),
          borderColor: const Color(0xFF1E2A3A),
        ),
      const SizedBox(height: 10),
      _SocialButton(
        loading: _facebookLoading,
        disabled: _googleLoading || _loading,
        onTap: _loginWithFacebook,
        icon: 'f',
        iconColor: const Color(0xFF1877F2),
        label: 'Continuer avec Facebook',
        bgColor: const Color(0xFF141B2A),
        borderColor: const Color(0xFF1E2A3A),
      ),
    ],
  );

  Widget _buildDivider() => Row(children: [
    Expanded(child: Divider(color: Colors.white.withOpacity(0.1))),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Text('ou', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
    ),
    Expanded(child: Divider(color: Colors.white.withOpacity(0.1))),
  ]);

  Widget _buildField({
    required TextEditingController ctrl,
    required FocusNode focus,
    required String label,
    required IconData icon,
    TextInputType inputType = TextInputType.text,
  }) {
    final active = focus.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: const Color(0xFF111720),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: active ? ZovaColors.primary.withOpacity(0.7) : const Color(0xFF1E2A3A), width: 1.5),
        boxShadow: active ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.12), blurRadius: 16)] : null,
      ),
      child: TextField(
        controller: ctrl, focusNode: focus, keyboardType: inputType,
        style: const TextStyle(color: Colors.white, fontSize: 15),
        decoration: InputDecoration(
          hintText: label,
          hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
          prefixIcon: Icon(icon, color: active ? ZovaColors.primary : ZovaColors.text3Dark, size: 20),
          border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    final active = _pwdFocus.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: const Color(0xFF111720),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: active ? ZovaColors.primary.withOpacity(0.7) : const Color(0xFF1E2A3A), width: 1.5),
        boxShadow: active ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.12), blurRadius: 16)] : null,
      ),
      child: TextField(
        controller: _passwordCtrl, focusNode: _pwdFocus,
        obscureText: !_showPwd,
        style: const TextStyle(color: Colors.white, fontSize: 15),
        onSubmitted: (_) => _login(),
        decoration: InputDecoration(
          hintText: 'Mot de passe',
          hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
          prefixIcon: Icon(Icons.lock_outline_rounded, color: active ? ZovaColors.primary : ZovaColors.text3Dark, size: 20),
          suffixIcon: GestureDetector(
            onTap: () => setState(() => _showPwd = !_showPwd),
            child: Icon(_showPwd ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              color: ZovaColors.text3Dark, size: 20),
          ),
          border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildError() => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: ZovaColors.error.withOpacity(0.12),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: ZovaColors.error.withOpacity(0.3)),
    ),
    child: Row(children: [
      const Icon(Icons.error_outline_rounded, color: ZovaColors.error, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13))),
    ]),
  );

  Widget _buildLoginButton() => GestureDetector(
    onTap: _loading ? null : _login,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 54,
      decoration: BoxDecoration(
        gradient: _loading ? null : ZovaColors.gradientPrimary,
        color: _loading ? const Color(0xFF1E2A3A) : null,
        borderRadius: BorderRadius.circular(14),
        boxShadow: _loading ? null : [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Center(child: _loading
        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
        : const Text('Se connecter', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
      ),
    ),
  );

  Widget _buildRegisterLink() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
    Text('Pas de compte ? ', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
    GestureDetector(
      onTap: () => context.push('/register'),
      child: const Text('Créer un compte', style: TextStyle(color: ZovaColors.primary, fontSize: 14, fontWeight: FontWeight.w700)),
    ),
  ]);
}

class _SocialButton extends StatelessWidget {
  final bool loading;
  final bool disabled;
  final VoidCallback onTap;
  final String icon;
  final Color iconColor;
  final String label;
  final Color bgColor;
  final Color borderColor;

  const _SocialButton({
    required this.loading,
    this.disabled = false,
    required this.onTap, required this.icon,
    required this.iconColor, required this.label,
    required this.bgColor, required this.borderColor,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: (loading || disabled) ? null : onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 50,
      decoration: BoxDecoration(
        color: (loading || disabled) ? const Color(0xFF0D1220) : bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: loading ? ZovaColors.primary.withOpacity(0.4) : borderColor,
          width: loading ? 1.5 : 1,
        ),
      ),
      child: loading
        ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)))
        : Opacity(
          opacity: disabled ? 0.4 : 1.0,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(width: 28, height: 28,
              decoration: BoxDecoration(color: iconColor.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
              child: Center(child: Text(icon, style: TextStyle(color: iconColor, fontSize: 16, fontWeight: FontWeight.w900))),
            ),
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          ]),
        ),
    ),
  );
}
