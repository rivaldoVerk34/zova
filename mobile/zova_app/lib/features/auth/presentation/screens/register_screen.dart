import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/i18n/app_localizations.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/services/secure_storage_service.dart';
import '../widgets/auth_curved_shell.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _pwdFocus = FocusNode();

  bool _loading = false;
  bool _showPwd = false;
  bool _agreed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    for (final f in [_nameFocus, _emailFocus, _pwdFocus]) {
      f.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _pwdCtrl.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _pwdFocus.dispose();
    super.dispose();
  }

  String? _validate() {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pwd = _pwdCtrl.text;

    if (name.isEmpty || email.isEmpty || pwd.isEmpty) return 'Veuillez remplir tous les champs';
    if (!RegExp(r'^[a-zA-Z0-9._]{3,30}$').hasMatch(name)) {
      return 'Pseudo : 3 à 30 caractères (lettres, chiffres, . ou _)';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return 'Adresse email invalide';
    if (pwd.length < 8 ||
        !RegExp(r'[A-Z]').hasMatch(pwd) ||
        !RegExp(r'[a-z]').hasMatch(pwd) ||
        !RegExp(r'\d').hasMatch(pwd)) {
      return 'Mot de passe : 8+ car., 1 majuscule, 1 minuscule et 1 chiffre';
    }
    if (!_agreed) return 'Vous devez accepter les conditions d\'utilisation';
    return null;
  }

  Future<void> _register() async {
    final err = _validate();
    if (err != null) {
      setState(() => _error = err);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.register(_nameCtrl.text.trim(), _emailCtrl.text.trim(), _pwdCtrl.text);
      final storage = SecureStorageService.instance;
      if (res['accessToken'] != null) {
        await storage.write(key: 'access_token', value: res['accessToken'] as String);
        await storage.write(key: 'refresh_token', value: res['refreshToken'] as String? ?? '');
      }
      await ref.read(authStateProvider.notifier).loadUser();
      if (mounted) context.go('/feed');
    } catch (e) {
      if (mounted) {
        final msg = e is ZovaApiException
            ? e.message
            : e.toString().replaceAll('Exception: ', '');
        setState(() => _error = msg);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final registerLabel = AppTranslations.text(context, 'register', 'Créer un compte');
    final loginLabel = AppTranslations.text(context, 'login', 'Se connecter');

    return AuthCurvedShell(
      subtitle: 'Créez votre compte pour commencer.',
      onBack: () => context.canPop() ? context.pop() : context.go('/login'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            registerLabel,
            style: const TextStyle(
              color: Color(0xFF0B0B0F),
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 20),

          AuthLabelField(
            label: 'Nom d\'utilisateur',
            hint: 'ex: marie_curie',
            controller: _nameCtrl,
            focusNode: _nameFocus,
          ),
          const SizedBox(height: 14),

          AuthLabelField(
            label: 'Adresse email',
            hint: 'nom@exemple.com',
            controller: _emailCtrl,
            focusNode: _emailFocus,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 14),

          AuthLabelField(
            label: 'Mot de passe',
            hint: 'Min. 8 caractères',
            controller: _pwdCtrl,
            focusNode: _pwdFocus,
            obscureText: !_showPwd,
            onSubmitted: (_) => _register(),
            suffixIcon: GestureDetector(
              onTap: () => setState(() => _showPwd = !_showPwd),
              child: Icon(
                _showPwd ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: const Color(0xFF6B7280),
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 16),

          GestureDetector(
            onTap: () => setState(() => _agreed = !_agreed),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: _agreed ? const Color(0xFF0B0B0F) : Colors.transparent,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: _agreed ? const Color(0xFF0B0B0F) : const Color(0xFF9CA3AF),
                      width: 1.5,
                    ),
                  ),
                  child: _agreed ? const Icon(Icons.check_rounded, color: Colors.white, size: 13) : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12, height: 1.4),
                      children: [
                        const TextSpan(text: 'J\'accepte les '),
                        TextSpan(
                          text: 'Conditions d\'utilisation',
                          style: const TextStyle(
                            color: Color(0xFF0B0B0F),
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () => _showLegalDialog(
                              'Conditions d\'utilisation ZOVA',
                              '1. Transactions sécurisées par séquestre : les fonds sont conservés jusqu\'à la confirmation de livraison (QR code ou validation).\n\n'
                              '2. Respect des règles commerciales : les vendeurs s\'engagent à livrer des produits conformes et authentiques.\n\n'
                              '3. Frais transparents : 5% sur les ventes, 8% sur les enchères (5% pour les Vendeurs Certifiés Or).',
                            ),
                        ),
                        const TextSpan(text: ' et la '),
                        TextSpan(
                          text: 'Politique de confidentialité',
                          style: const TextStyle(
                            color: Color(0xFF0B0B0F),
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () => _showLegalDialog(
                              'Politique de confidentialité ZOVA',
                              '• Chiffrement : vos mots de passe sont hachés et vos sessions protégées par jetons JWT et stockage sécurisé.\n\n'
                              '• Messagerie privée : l\'accès aux conversations et canaux temps réel est strictement réservé aux participants vérifiés.\n\n'
                              '• Vos données personnelles et bancaires ne sont jamais revendues à des tiers.',
                            ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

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
            label: registerLabel,
            loading: _loading,
            onTap: _register,
          ),
          const SizedBox(height: 18),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Déjà un compte ? ', style: TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
              GestureDetector(
                onTap: () => context.go('/login'),
                child: Text(
                  loginLabel,
                  style: const TextStyle(color: Color(0xFF0B0B0F), fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showLegalDialog(String title, String body) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: const TextStyle(color: Color(0xFF0B0B0F), fontSize: 17, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Text(body, style: const TextStyle(color: Color(0xFF4B5563), fontSize: 13, height: 1.5)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer', style: TextStyle(color: Color(0xFF0B0B0F), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
