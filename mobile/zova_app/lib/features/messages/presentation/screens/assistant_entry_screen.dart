import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/zova_api.dart';
import 'assistant_chat_screen.dart';

class AssistantEntryScreen extends ConsumerStatefulWidget {
  const AssistantEntryScreen({super.key});

  @override
  ConsumerState<AssistantEntryScreen> createState() =>
      _AssistantEntryScreenState();
}

class _AssistantEntryScreenState extends ConsumerState<AssistantEntryScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _glowAnim;
  bool _hasError = false;
  String _errorMessage = '';
  String? _conversationId;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _glowAnim = Tween<double>(begin: 6.0, end: 28.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _loadConversation();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadConversation() async {
    if (!mounted) return;
    setState(() {
      _hasError = false;
      _errorMessage = '';
    });
    try {
      final data = await ref.read(zovaApiProvider).getAssistantConversationId();
      if (!mounted) return;
      final conversationId =
          (data['conversationId'] ?? data['id'] ?? '').toString();
      setState(() => _conversationId = conversationId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_conversationId != null) {
      return AssistantChatScreen(conversationId: _conversationId!);
    }
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D18),
      body: Center(
        child: _hasError ? _buildError() : _buildLoading(),
      ),
    );
  }

  Widget _buildLoading() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _glowAnim,
          builder: (_, __) => Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF00E5FF), Color(0xFF7B4DFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00E5FF).withOpacity(0.7),
                  blurRadius: _glowAnim.value,
                  spreadRadius: _glowAnim.value * 0.3,
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 46,
            ),
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'ZOVA AI',
          style: TextStyle(
            color: Color(0xFF00E5FF),
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Copilote IA • Connexion en cours…',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 13,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 32),
        const SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00E5FF)),
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.red.withOpacity(0.12),
            border: Border.all(color: Colors.red.withOpacity(0.4), width: 1.5),
          ),
          child: const Icon(Icons.wifi_off_rounded, color: Colors.redAccent, size: 36),
        ),
        const SizedBox(height: 20),
        const Text(
          'ZOVA AI',
          style: TextStyle(
            color: Color(0xFF00E5FF),
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Impossible de joindre le serveur.',
          style: TextStyle(color: Colors.white70, fontSize: 14),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          _errorMessage.isNotEmpty
              ? _errorMessage
              : 'Vérifiez votre connexion internet.',
          style: const TextStyle(color: Colors.white38, fontSize: 12),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 28),
        GestureDetector(
          onTap: _loadConversation,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00E5FF), Color(0xFF7B4DFF)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00E5FF).withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Text(
              'Réessayer',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
