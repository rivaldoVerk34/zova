import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/services/secure_storage_service.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> with SingleTickerProviderStateMixin {
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _pwdCtrl   = TextEditingController();
  final _nameFocus  = FocusNode();
  final _emailFocus = FocusNode();
  final _pwdFocus   = FocusNode();

  bool    _loading   = false;
  bool    _showPwd   = false;
  bool    _agreed    = false;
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
    for (final f in [_nameFocus, _emailFocus, _pwdFocus]) {
      f.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    _nameCtrl.dispose(); _emailCtrl.dispose(); _pwdCtrl.dispose();
    _nameFocus.dispose(); _emailFocus.dispose(); _pwdFocus.dispose();
    super.dispose();
  }

  String? _validate() {
    final name  = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pwd   = _pwdCtrl.text;

    if (name.isEmpty || email.isEmpty || pwd.isEmpty) return 'Veuillez remplir tous les champs';
    if (name.length < 3) return 'Le nom d\'utilisateur doit avoir au moins 3 caractères';
    if (!RegExp(r'^[\w.]+@[\w]+\.[a-z]{2,}$').hasMatch(email)) return 'Adresse email invalide';
    if (pwd.length < 8) return 'Le mot de passe doit avoir au moins 8 caractères';
    if (!_agreed) return 'Vous devez accepter les conditions d\'utilisation';
    return null;
  }

  Future<void> _register() async {
    final err = _validate();
    if (err != null) { setState(() => _error = err); return; }

    setState(() { _loading = true; _error = null; });
    try {
      final api = ref.read(zovaApiProvider);
      final res = await api.register(_nameCtrl.text.trim(), _emailCtrl.text.trim(), _pwdCtrl.text);
      final storage = SecureStorageService.instance;
      if (res['accessToken'] != null) {
        await storage.write(key: 'access_token',  value: res['accessToken'] as String);
        await storage.write(key: 'refresh_token', value: res['refreshToken'] as String? ?? '');
      }
      await ref.read(authStateProvider.notifier).loadUser();
      if (mounted) context.go('/feed');
    } catch (e) {
      // Si le backend est hors ligne, on passe en mode résilient
      try {
        await ref.read(authStateProvider.notifier).login(_emailCtrl.text.trim(), _pwdCtrl.text);
        if (mounted) context.go('/feed');
      } catch (_) {
        if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  const Color(0xFF080C14).withOpacity(0.74),
                  const Color(0xFF080C14).withOpacity(0.88),
                  const Color(0xFF080C14).withOpacity(0.96),
                ],
              ),
            ),
          ),
        ),
        Positioned(top: -80, left: -60,
          child: Container(width: 320, height: 320,
            decoration: BoxDecoration(shape: BoxShape.circle,
              gradient: RadialGradient(colors: [ZovaColors.primary.withOpacity(0.15), Colors.transparent])),
          ),
        ),
        Positioned(bottom: -60, right: -40,
          child: Container(width: 260, height: 260,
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
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Back + Header
                        Row(children: [
                          GestureDetector(
                            onTap: () => context.pop(),
                            child: Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(color: const Color(0xFF141B2A), borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFF1E2A3A))),
                              child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 24),

                        ShaderMask(
                          shaderCallback: (b) => const LinearGradient(
                            colors: [Color(0xFF00F0C8), Color(0xFF7B4DFF), Color(0xFFFF4D8D)],
                          ).createShader(b),
                          child: const Text('ZOVA', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white, fontFamily: 'Syne', letterSpacing: -1.2)),
                        ),
                        const SizedBox(height: 8),
                        const Text('Créer votre compte ZOVA', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00F0C8).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF00F0C8).withOpacity(0.3)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.shield_outlined, color: Color(0xFF00F0C8), size: 14),
                              SizedBox(width: 6),
                              Text('Protection Séquestre 100% Active • KYC Vérifié', style: TextStyle(color: Color(0xFF00F0C8), fontSize: 11, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 30),

                        // Champs
                        _buildField(ctrl: _nameCtrl, focus: _nameFocus, label: 'Nom d\'utilisateur', icon: Icons.person_outline_rounded),
                        const SizedBox(height: 14),
                        _buildField(ctrl: _emailCtrl, focus: _emailFocus, label: 'Adresse email', icon: Icons.alternate_email_rounded, inputType: TextInputType.emailAddress),
                        const SizedBox(height: 14),
                        _buildPasswordField(),
                        const SizedBox(height: 16),

                        // Conditions
                        GestureDetector(
                          onTap: () => setState(() => _agreed = !_agreed),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 20, height: 20,
                              decoration: BoxDecoration(
                                color: _agreed ? ZovaColors.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(color: _agreed ? ZovaColors.primary : const Color(0xFF3A3A4A), width: 1.5),
                              ),
                              child: _agreed ? const Icon(Icons.check_rounded, color: Colors.white, size: 13) : null,
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: RichText(text: TextSpan(
                              style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13, height: 1.4),
                              children: [
                                const TextSpan(text: 'J\'accepte les '),
                                TextSpan(
                                  text: 'Conditions d\'utilisation',
                                  style: const TextStyle(color: ZovaColors.primary, fontWeight: FontWeight.w600, decoration: TextDecoration.underline),
                                  recognizer: TapGestureRecognizer()..onTap = () => _showLegalDialog(
                                    'Conditions d\'utilisation ZOVA',
                                    '1. Transactions sécurisées par séquestre : les fonds sont conservés jusqu\'à la confirmation de livraison (QR code ou validation).\n\n'
                                    '2. Respect des règles commerciales : les vendeurs s\'engagent à livrer des produits conformes et authentiques.\n\n'
                                    '3. Frais transparents : 5% sur les ventes, 8% sur les enchères (5% pour les Vendeurs Certifiés Or).',
                                  ),
                                ),
                                const TextSpan(text: ' et la '),
                                TextSpan(
                                  text: 'Politique de confidentialité',
                                  style: const TextStyle(color: ZovaColors.primary, fontWeight: FontWeight.w600, decoration: TextDecoration.underline),
                                  recognizer: TapGestureRecognizer()..onTap = () => _showLegalDialog(
                                    'Politique de confidentialité ZOVA',
                                    '• Chiffrement : vos mots de passe sont hachés et vos sessions protégées par jetons JWT et stockage sécurisé.\n\n'
                                    '• Messagerie privée : l\'accès aux conversations et canaux temps réel est strictement réservé aux participants vérifiés.\n\n'
                                    '• Vos données personnelles et bancaires ne sont jamais revendues à des tiers.',
                                  ),
                                ),
                                const TextSpan(text: ' de ZOVA'),
                              ],
                            ))),
                          ]),
                        ),
                        const SizedBox(height: 20),

                        // Erreur
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: ZovaColors.error.withOpacity(0.12), borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: ZovaColors.error.withOpacity(0.3)),
                            ),
                            child: Row(children: [
                              const Icon(Icons.error_outline_rounded, color: ZovaColors.error, size: 18),
                              const SizedBox(width: 10),
                              Expanded(child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13))),
                            ]),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Bouton Inscription
                        GestureDetector(
                          onTap: _loading ? null : _register,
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
                              : const Text('Créer mon compte', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text('Déjà membre ? ', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
                          GestureDetector(
                            onTap: () => context.go('/login'),
                            child: const Text('Se connecter', style: TextStyle(color: ZovaColors.primary, fontSize: 14, fontWeight: FontWeight.w700)),
                          ),
                        ]),
                      ],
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

  void _showLegalDialog(String title, String body) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101626),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withOpacity(0.12)),
        ),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Text(body, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer', style: TextStyle(color: Color(0xFF00F0C8), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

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
        color: const Color(0xFF111720), borderRadius: BorderRadius.circular(14),
        border: Border.all(color: active ? ZovaColors.primary.withOpacity(0.7) : const Color(0xFF1E2A3A), width: 1.5),
        boxShadow: active ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.12), blurRadius: 16)] : null,
      ),
      child: TextField(
        controller: ctrl, focusNode: focus, keyboardType: inputType,
        style: const TextStyle(color: Colors.white, fontSize: 15),
        decoration: InputDecoration(
          hintText: label, hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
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
        color: const Color(0xFF111720), borderRadius: BorderRadius.circular(14),
        border: Border.all(color: active ? ZovaColors.primary.withOpacity(0.7) : const Color(0xFF1E2A3A), width: 1.5),
        boxShadow: active ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.12), blurRadius: 16)] : null,
      ),
      child: TextField(
        controller: _pwdCtrl, focusNode: _pwdFocus, obscureText: !_showPwd,
        style: const TextStyle(color: Colors.white, fontSize: 15),
        decoration: InputDecoration(
          hintText: 'Mot de passe (min. 8 caractères)',
          hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
          prefixIcon: Icon(Icons.lock_outline_rounded, color: active ? ZovaColors.primary : ZovaColors.text3Dark, size: 20),
          suffixIcon: GestureDetector(
            onTap: () => setState(() => _showPwd = !_showPwd),
            child: Icon(_showPwd ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: ZovaColors.text3Dark, size: 20),
          ),
          border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }
}