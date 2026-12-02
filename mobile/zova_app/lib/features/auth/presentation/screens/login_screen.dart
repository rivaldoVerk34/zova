import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/i18n/app_localizations.dart';
import '../../../../core/services/facebook_oauth_service.dart';
import '../widgets/auth_curved_shell.dart';
import '../widgets/google_button_web.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _emailFocus = FocusNode();
  final _pwdFocus = FocusNode();

  bool _loading = false;
  bool _googleLoading = false;
  bool _facebookLoading = false;
  bool _showPwd = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _emailFocus.addListener(() => setState(() {}));
    _pwdFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _emailFocus.dispose();
    _pwdFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final pwd = _passwordCtrl.text;
    if (email.isEmpty || pwd.isEmpty) {
      setState(() => _error = 'Veuillez remplir tous les champs');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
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
    setState(() {
      _googleLoading = true;
      _error = null;
    });
    try {
      final googleUser = await GoogleSignIn(scopes: ['email', 'profile']).signIn();
      if (googleUser == null) return;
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
    setState(() {
      _facebookLoading = true;
      _error = null;
    });
    try {
      final fbToken = await FacebookOAuthService.signIn(context);
      if (fbToken == null) return;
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
    final loginLabel = AppTranslations.text(context, 'login', 'Se connecter');
    final registerLabel = AppTranslations.text(context, 'register', 'Créer un compte');

    return AuthCurvedShell(
      subtitle: 'Bon retour ! Connectez-vous pour continuer.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            loginLabel,
            style: const TextStyle(
              color: Color(0xFF0B0B0F),
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 22),

          AuthLabelField(
            label: 'Email ou nom d\'utilisateur',
            hint: 'nom@exemple.com',
            controller: _emailCtrl,
            focusNode: _emailFocus,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),

          AuthLabelField(
            label: 'Mot de passe',
            hint: '••••••••',
            controller: _passwordCtrl,
            focusNode: _pwdFocus,
            obscureText: !_showPwd,
            onSubmitted: (_) => _login(),
            suffixIcon: GestureDetector(
              onTap: () => setState(() => _showPwd = !_showPwd),
              child: Icon(
                _showPwd ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: const Color(0xFF6B7280),
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 10),

          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () => context.push('/forgot-password'),
              child: const Text(
                'Mot de passe oublié ?',
                style: TextStyle(
                  color: Color(0xFF374151),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          AuthPrimaryPillButton(
            label: loginLabel,
            loading: _loading,
            onTap: _login,
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              const Expanded(child: Divider(color: Color(0xFFE5E7EB))),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('Ou', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 12, fontWeight: FontWeight.w500)),
              ),
              const Expanded(child: Divider(color: Color(0xFFE5E7EB))),
            ],
          ),
          const SizedBox(height: 16),

          if (kIsWeb) ...[
            Center(child: buildGoogleWebButton(onCredential: _handleGoogleCredential)),
            const SizedBox(height: 12),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AuthCircleOAuthButton(
                tooltip: 'Facebook',
                loading: _facebookLoading,
                disabled: _googleLoading || _loading,
                onTap: _loginWithFacebook,
                child: const Text(
                  'f',
                  style: TextStyle(color: Color(0xFF1877F2), fontSize: 22, fontWeight: FontWeight.w900),
                ),
              ),
              if (!kIsWeb) ...[
                const SizedBox(width: 18),
                AuthCircleOAuthButton(
                  tooltip: 'Google',
                  loading: _googleLoading,
                  disabled: _facebookLoading || _loading,
                  onTap: _loginWithGoogle,
                  child: const Text(
                    'G',
                    style: TextStyle(color: Color(0xFF4285F4), fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Pas encore de compte ? ', style: TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
              GestureDetector(
                onTap: () => context.push('/register'),
                child: Text(
                  registerLabel,
                  style: const TextStyle(color: Color(0xFF0B0B0F), fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Center(
            child: GestureDetector(
              onTap: () => context.go('/feed'),
              child: const Text(
                'Explorer sans compte →',
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
