import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  int _step = 0;
  final _emailCtrl   = TextEditingController();
  final _emailFocus  = FocusNode();
  final _otpCtrls    = List.generate(6, (_) => TextEditingController());
  final _otpFocuses  = List.generate(6, (_) => FocusNode());
  final _pwdCtrl     = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _pwdFocus    = FocusNode();
  final _confirmFocus= FocusNode();
  bool _showPwd = false, _showConfirm = false;
  bool _loading = false, _canResend = false;
  int  _resendIn = 59;
  String? _error;
  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
    for (final f in [_emailFocus, _pwdFocus, _confirmFocus]) f.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailCtrl.dispose(); _emailFocus.dispose();
    for (final c in _otpCtrls)   c.dispose();
    for (final f in _otpFocuses) f.dispose();
    _pwdCtrl.dispose(); _confirmCtrl.dispose();
    _pwdFocus.dispose(); _confirmFocus.dispose();
    super.dispose();
  }

  void _nextStep() { _animCtrl.reset(); setState(() { _step++; _error = null; }); _animCtrl.forward(); }

  Future<void> _sendOtp() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) { setState(() => _error = 'Email invalide'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(zovaApiProvider).sendOtp(email, 'reset_password');
      _startResendTimer();
      _nextStep();
      WidgetsBinding.instance.addPostFrameCallback((_) => _otpFocuses[0].requestFocus());
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrls.map((c) => c.text).join();
    if (code.length < 6) { setState(() => _error = 'Saisis les 6 chiffres'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(zovaApiProvider).verifyOtp(_emailCtrl.text.trim(), code, 'reset_password');
      _nextStep();
      WidgetsBinding.instance.addPostFrameCallback((_) => _pwdFocus.requestFocus());
    } catch (e) {
      setState(() => _error = 'Code incorrect ou expiré');
    } finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _resetPassword() async {
    final pwd = _pwdCtrl.text;
    if (pwd.length < 8) { setState(() => _error = '8 caractères minimum'); return; }
    if (pwd != _confirmCtrl.text) { setState(() => _error = 'Les mots de passe ne correspondent pas'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(zovaApiProvider).changePasswordWithOtp(
        email: _emailCtrl.text.trim(),
        otp: _otpCtrls.map((c) => c.text).join(),
        newPassword: pwd,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Row(children: [
          Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
          SizedBox(width: 8), Text('Mot de passe réinitialisé !'),
        ]),
        backgroundColor: ZovaColors.success, behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));
      context.go('/login');
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally { if (mounted) setState(() => _loading = false); }
  }

  void _startResendTimer() async {
    setState(() { _resendIn = 59; _canResend = false; });
    for (int i = 59; i >= 0; i--) {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      setState(() { _resendIn = i; if (i == 0) _canResend = true; });
    }
  }

  double get _pwdStrength {
    final p = _pwdCtrl.text; if (p.isEmpty) return 0; double s = 0;
    if (p.length >= 8) s += 0.25;
    if (p.contains(RegExp(r'[A-Z]'))) s += 0.25;
    if (p.contains(RegExp(r'[0-9]'))) s += 0.25;
    if (p.contains(RegExp(r'[!@#\$%&*]'))) s += 0.25;
    return s;
  }

  Color get _pwdColor {
    if (_pwdStrength <= 0.25) return ZovaColors.error;
    if (_pwdStrength <= 0.5)  return ZovaColors.warning;
    if (_pwdStrength <= 0.75) return const Color(0xFF00B4D8);
    return ZovaColors.success;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080810),
      body: Stack(children: [
        Positioned(top: -80, right: -60, child: Container(width: 260, height: 260,
          decoration: BoxDecoration(shape: BoxShape.circle,
            gradient: RadialGradient(colors: [ZovaColors.primary.withOpacity(0.12), Colors.transparent])))),
        Positioned(bottom: -60, left: -40, child: Container(width: 200, height: 200,
          decoration: BoxDecoration(shape: BoxShape.circle,
            gradient: RadialGradient(colors: [ZovaColors.secondary.withOpacity(0.10), Colors.transparent])))),
        SafeArea(child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(children: [
              GestureDetector(
                onTap: () => _step > 0 ? setState(() { _step--; _error = null; }) : context.go('/login'),
                child: Container(width: 42, height: 42,
                  decoration: BoxDecoration(color: const Color(0xFF131320),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ZovaColors.bg4.withOpacity(0.5))),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16))),
              const Spacer(),
              Row(children: List.generate(3, (i) => Container(
                margin: const EdgeInsets.only(left: 6),
                width: _step == i ? 24 : 8, height: 8,
                decoration: BoxDecoration(
                  color: i <= _step ? ZovaColors.primary : ZovaColors.bg4,
                  borderRadius: BorderRadius.circular(4))))),
            ])),
          Expanded(child: FadeTransition(opacity: _fadeAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Container(width: 72, height: 72,
                  decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))]),
                  child: Center(child: Icon(
                    _step == 0 ? Icons.lock_reset_rounded : _step == 1 ? Icons.sms_rounded : Icons.lock_rounded,
                    color: Colors.white, size: 32)))),
                const SizedBox(height: 24),
                Center(child: Text(
                  _step == 0 ? 'Mot de passe oublié ?' : _step == 1 ? 'Vérifie ton email' : 'Nouveau mot de passe',
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, fontFamily: 'Syne'),
                  textAlign: TextAlign.center)),
                const SizedBox(height: 8),
                Center(child: Text(
                  _step == 0 ? 'Saisis ton email pour recevoir\nun code de réinitialisation'
                    : _step == 1 ? 'Code envoyé à\n${_emailCtrl.text.trim()}'
                    : 'Crée un nouveau mot de passe\nsécurisé pour ton compte',
                  style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14, height: 1.5),
                  textAlign: TextAlign.center)),
                const SizedBox(height: 36),
                if (_step == 0) ...[
                  _label('Adresse email'), const SizedBox(height: 8),
                  _field(controller: _emailCtrl, focusNode: _emailFocus,
                    hint: 'ton@email.com', icon: Icons.email_outlined,
                    keyboard: TextInputType.emailAddress, onSubmit: (_) => _sendOtp()),
                ],
                if (_step == 1) ...[
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (i) => _OtpBox(
                      controller: _otpCtrls[i], focusNode: _otpFocuses[i],
                      onChanged: (val) {
                        if (val.isNotEmpty && i < 5) _otpFocuses[i + 1].requestFocus();
                        if (val.isEmpty && i > 0)    _otpFocuses[i - 1].requestFocus();
                        if (_otpCtrls.every((c) => c.text.isNotEmpty)) _verifyOtp();
                      }))),
                  const SizedBox(height: 20),
                  Center(child: _canResend
                    ? GestureDetector(onTap: _sendOtp,
                        child: const Text('Renvoyer le code',
                          style: TextStyle(color: ZovaColors.primary, fontSize: 14, fontWeight: FontWeight.w600)))
                    : Text('Renvoyer dans ${_resendIn}s',
                        style: TextStyle(color: ZovaColors.text3Dark, fontSize: 14))),
                ],
                if (_step == 2) ...[
                  _label('Nouveau mot de passe'), const SizedBox(height: 8),
                  _field(controller: _pwdCtrl, focusNode: _pwdFocus,
                    hint: '8+ caractères', icon: Icons.lock_outline_rounded,
                    obscure: !_showPwd, onChanged: (_) => setState(() {}), next: _confirmFocus,
                    suffix: GestureDetector(onTap: () => setState(() => _showPwd = !_showPwd),
                      child: Padding(padding: const EdgeInsets.all(14),
                        child: Icon(_showPwd ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: ZovaColors.text3Dark, size: 20)))),
                  if (_pwdCtrl.text.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ClipRRect(borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: _pwdStrength, minHeight: 5,
                        backgroundColor: ZovaColors.bg4,
                        valueColor: AlwaysStoppedAnimation(_pwdColor))),
                  ],
                  const SizedBox(height: 16),
                  _label('Confirmer le mot de passe'), const SizedBox(height: 8),
                  _field(controller: _confirmCtrl, focusNode: _confirmFocus,
                    hint: 'Répète ton mot de passe', icon: Icons.lock_rounded,
                    obscure: !_showConfirm, onSubmit: (_) => _resetPassword(),
                    suffix: GestureDetector(onTap: () => setState(() => _showConfirm = !_showConfirm),
                      child: Padding(padding: const EdgeInsets.all(14),
                        child: Icon(_showConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: ZovaColors.text3Dark, size: 20)))),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: ZovaColors.error.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ZovaColors.error.withOpacity(0.25))),
                    child: Row(children: [
                      const Icon(Icons.error_outline_rounded, color: ZovaColors.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13))),
                    ])),
                ],
                const SizedBox(height: 32),
                if (_step != 1) GestureDetector(
                  onTap: _loading ? null : (_step == 0 ? _sendOtp : _resetPassword),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200), height: 56,
                    decoration: BoxDecoration(
                      gradient: _loading ? null : ZovaColors.gradientPrimary,
                      color: _loading ? ZovaColors.bg4 : null,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: _loading ? null : [BoxShadow(color: ZovaColors.primary.withOpacity(0.35), blurRadius: 20, offset: const Offset(0, 8))]),
                    child: Center(child: _loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(_step == 0 ? 'Envoyer le code' : 'Réinitialiser',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700))))),
                const SizedBox(height: 20),
                Center(child: GestureDetector(onTap: () => context.go('/login'),
                  child: Text('Retour à la connexion',
                    style: TextStyle(color: ZovaColors.text3Dark, fontSize: 14,
                      decoration: TextDecoration.underline, decorationColor: ZovaColors.text3Dark)))),
              ]),
            ))),
        ])),
      ]),
    );
  }

  Widget _label(String t) => Text(t, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600));

  Widget _field({required TextEditingController controller, required FocusNode focusNode,
    required String hint, required IconData icon, bool obscure = false, Widget? suffix,
    TextInputType? keyboard, FocusNode? next, ValueChanged<String>? onChanged, ValueChanged<String>? onSubmit}) {
    return AnimatedContainer(duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
        boxShadow: focusNode.hasFocus ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.2), blurRadius: 16, offset: const Offset(0, 4))] : []),
      child: TextField(controller: controller, focusNode: focusNode,
        obscureText: obscure, keyboardType: keyboard, onChanged: onChanged,
        textInputAction: next != null ? TextInputAction.next : TextInputAction.done,
        onSubmitted: onSubmit ?? (next != null ? (_) => next.requestFocus() : null),
        style: const TextStyle(color: Colors.white, fontSize: 15),
        decoration: InputDecoration(hintText: hint,
          hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
          filled: true, fillColor: focusNode.hasFocus ? const Color(0xFF18182A) : const Color(0xFF131320),
          prefixIcon: Icon(icon, color: focusNode.hasFocus ? ZovaColors.primary : ZovaColors.text3Dark, size: 20),
          suffixIcon: suffix,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: ZovaColors.bg4.withOpacity(0.5))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: ZovaColors.bg4.withOpacity(0.5))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18)),
        onTap: () => setState(() {})));
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  const _OtpBox({required this.controller, required this.focusNode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 46, height: 56,
      child: TextField(controller: controller, focusNode: focusNode,
        textAlign: TextAlign.center, maxLength: 1,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
        decoration: InputDecoration(counterText: '', filled: true,
          fillColor: controller.text.isNotEmpty ? ZovaColors.primary.withOpacity(0.12) : const Color(0xFF131320),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: ZovaColors.bg4.withOpacity(0.5))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: controller.text.isNotEmpty ? ZovaColors.primary : ZovaColors.bg4.withOpacity(0.5))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: ZovaColors.primary, width: 2))),
        onChanged: onChanged));
  }
}
