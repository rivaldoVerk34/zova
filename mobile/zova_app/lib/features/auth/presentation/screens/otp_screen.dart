import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class OtpScreen extends ConsumerStatefulWidget {
  final String identifier;
  const OtpScreen({super.key, required this.identifier});
  @override ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> with SingleTickerProviderStateMixin {
  final _controllers = List.generate(6, (_) => TextEditingController());
  final _focusNodes   = List.generate(6, (_) => FocusNode());
  bool   _loading  = false;
  bool   _verified = false;
  int    _resendIn = 59;
  String? _error;
  late AnimationController _successAnim;

  @override
  void initState() {
    super.initState();
    _successAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _startResendTimer();
    // Focus sur le premier champ
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNodes[0].requestFocus());
  }

  @override
  void dispose() {
    _successAnim.dispose();
    for (final c in _controllers) c.dispose();
    for (final f in _focusNodes) f.dispose();
    super.dispose();
  }

  void _startResendTimer() async {
    for (int i = 59; i >= 0; i--) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) setState(() => _resendIn = i);
    }
  }

  String get _code => _controllers.map((c) => c.text).join();

  Future<void> _verify() async {
    if (_code.length < 6) {
      setState(() => _error = 'Entre les 6 chiffres du code'); return;
    }
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final api = ref.read(zovaApiProvider);
      await api.verifyOtp(widget.identifier, _code, 'verify_account');
      if (mounted) {
        setState(() => _verified = true);
        await _successAnim.forward();
        await Future.delayed(const Duration(milliseconds: 1200));
        if (mounted) context.go('/auth/login');
      }
    } catch (e) {
      if (mounted) setState(() { _error = 'Code incorrect ou expiré. Réessaie.'; _loading = false; });
      // Vider les champs en cas d'erreur
      for (final c in _controllers) c.clear();
      _focusNodes[0].requestFocus();
    } finally {
      if (mounted && !_verified) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    if (_resendIn > 0) return;
    try {
      final api = ref.read(zovaApiProvider);
      await api.sendOtp(widget.identifier, 'verify_account');
      setState(() => _resendIn = 59);
      _startResendTimer();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Code renvoyé !', style: TextStyle(color: Colors.white)),
        backgroundColor: ZovaColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Impossible de renvoyer le code. Réessaie.', style: TextStyle(color: Colors.white)),
          backgroundColor: ZovaColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0A0A0F), Color(0xFF0d1a2a)],
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [

              // Back
              Align(alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => context.pop(),
                  child: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(color: ZovaColors.bg3, borderRadius: BorderRadius.circular(12), border: Border.all(color: ZovaColors.bg4)),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                  ),
                )),

              const SizedBox(height: 40),

              // Icône
              AnimatedBuilder(
                animation: _successAnim,
                builder: (_, __) => Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: _verified
                      ? ZovaColors.success.withOpacity(0.15)
                      : ZovaColors.accent.withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _verified
                        ? ZovaColors.success.withOpacity(0.4)
                        : ZovaColors.accent.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: Center(child: Text(
                    _verified ? '✅' : '📩',
                    style: const TextStyle(fontSize: 36),
                  )),
                ),
              ),

              const SizedBox(height: 24),

              Text(
                _verified ? 'Compte vérifié !' : 'Vérifie ton email',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Syne', letterSpacing: -1),
              ),
              const SizedBox(height: 8),
              Text('Code envoyé à', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
              const SizedBox(height: 4),
              Text(
                widget.identifier,
                style: const TextStyle(color: ZovaColors.accent, fontWeight: FontWeight.w600, fontSize: 15),
              ),

              const SizedBox(height: 40),

              // Champs OTP
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (i) => _OtpBox(
                  controller: _controllers[i],
                  focusNode:  _focusNodes[i],
                  verified:   _verified,
                  onChanged: (v) {
                    if (v.isNotEmpty && i < 5) {
                      _focusNodes[i + 1].requestFocus();
                    }
                    if (v.isEmpty && i > 0) {
                      _focusNodes[i - 1].requestFocus();
                    }
                    setState(() {});
                    // Auto-vérifier quand les 6 chiffres sont entrés
                    if (_code.length == 6 && !_loading) _verify();
                  },
                )),
              ),

              const SizedBox(height: 16),

              // Erreur
              if (_error != null) Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: ZovaColors.error.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: ZovaColors.error.withOpacity(0.3))),
                child: Row(children: [
                  const Icon(Icons.error_outline_rounded, color: ZovaColors.error, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13))),
                ]),
              ),

              const SizedBox(height: 32),

              // Bouton vérifier
              if (!_verified) Container(
                width: double.infinity, height: 54,
                decoration: BoxDecoration(
                  gradient: _code.length == 6 ? ZovaColors.gradientPrimary : null,
                  color: _code.length < 6 ? ZovaColors.bg3 : null,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ElevatedButton(
                  onPressed: _loading || _code.length < 6 ? null : _verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(
                        '✓ Vérifier le code',
                        style: TextStyle(color: _code.length == 6 ? Colors.white : ZovaColors.text3Dark, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                ),
              ),

              const SizedBox(height: 20),

              // Renvoyer le code
              GestureDetector(
                onTap: _resendIn == 0 ? _resend : null,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('Tu n\'as pas reçu le code ? ', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
                  Text(
                    _resendIn > 0 ? 'Renvoyer (${_resendIn}s)' : 'Renvoyer',
                    style: TextStyle(
                      color: _resendIn == 0 ? ZovaColors.primary : ZovaColors.text3Dark,
                      fontSize: 13, fontWeight: FontWeight.w600,
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool verified;
  final ValueChanged<String> onChanged;
  const _OtpBox({required this.controller, required this.focusNode, required this.verified, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final filled = controller.text.isNotEmpty;
    return SizedBox(
      width: 46, height: 58,
      child: TextField(
        controller:    controller,
        focusNode:     focusNode,
        onChanged:     onChanged,
        textAlign:     TextAlign.center,
        keyboardType:  TextInputType.number,
        maxLength:     1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: TextStyle(
          fontSize: 24, fontWeight: FontWeight.w800,
          color: verified ? ZovaColors.success : Colors.white,
          fontFamily: 'Syne',
        ),
        decoration: InputDecoration(
          counterText: '',
          filled:      true,
          fillColor:   verified
            ? ZovaColors.success.withOpacity(0.1)
            : filled ? ZovaColors.primary.withOpacity(0.15) : ZovaColors.bg3,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: verified ? ZovaColors.success : filled ? ZovaColors.primary : ZovaColors.bg4,
              width: 1.5,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: verified ? ZovaColors.success : filled ? ZovaColors.primary : ZovaColors.bg4,
              width: 1.5,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: ZovaColors.primary, width: 2),
          ),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}
