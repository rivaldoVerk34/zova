import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class _ParsedAction {
  final String route;
  final String label;
  const _ParsedAction({required this.route, required this.label});
}

class _ParsedMessage {
  final String cleanText;
  final List<_ParsedAction> actions;
  const _ParsedMessage({required this.cleanText, required this.actions});
}

_ParsedMessage _parseMessage(String raw) {
  final actionRegex = RegExp(r'\[ACTION:([^\|\]]+)\|([^\]]+)\]');
  final actions = <_ParsedAction>[];
  for (final match in actionRegex.allMatches(raw)) {
    final route = match.group(1)?.trim() ?? '';
    final label = match.group(2)?.trim() ?? '';
    if (route.isNotEmpty && label.isNotEmpty) {
      actions.add(_ParsedAction(route: route, label: label));
    }
  }
  final cleanText = raw.replaceAll(actionRegex, '').trim();
  return _ParsedMessage(cleanText: cleanText, actions: actions);
}

class AssistantChatScreen extends ConsumerStatefulWidget {
  final String conversationId;
  const AssistantChatScreen({super.key, required this.conversationId});

  @override
  ConsumerState<AssistantChatScreen> createState() => _AssistantChatScreenState();
}

class _AssistantChatScreenState extends ConsumerState<AssistantChatScreen>
    with TickerProviderStateMixin {
  final _msgCtrl = TextEditingController();
  final _scroll  = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  bool _sending = false;
  late AnimationController _typingCtrl;
  late AnimationController _pulseCtrl;

  static const _welcomeMsg = {
    'role': 'assistant',
    'content': '👋 **Bonjour ! Je suis votre Copilote IA ZOVA.**\n\n'
        'Connecté en direct à votre compte, je vous accompagne avec une intelligence sur-mesure :\n\n'
        '• 💳 **Finances & Retraits :** Solde en temps réel, retraits Express < 60s, dépôts Mobile Money\n'
        '• 📦 **Commandes & Séquestre :** Suivi en direct et garantie zéro risque\n'
        '• 🚀 **Croissance :** Booster vos vidéos avec ZOVA Promote\n'
        '• 👑 **Club VIP Gold :** Retraits gratuits, badge doré et bonus mensuels\n'
        '• ⚔️ **Live Battles PK :** Duels et monétisation 50/50 des cadeaux\n'
        '• 💡 **Conseils Stratégiques :** Produits rentables, copywriting et négociation\n\n'
        'Posez-moi n\'importe quelle question ! 😊\n'
        '[ACTION:/wallet|💳 Mon Portefeuille] [ACTION:/flash-sales|⚡ Ventes Flash]',
    'created_at': '',
  };

  static const List<String> _suggestions = [
    '💳 Mon solde & retraits',
    '🚀 Booster une vidéo',
    '👑 Avantages VIP Gold',
    '📦 Suivre ma commande',
    '🛡️ Vérification Badge Bleu',
    '⚔️ Règles Live Battle PK',
  ];

  @override
  void initState() {
    super.initState();
    _typingCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..repeat(reverse: true);
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _messages.add(_welcomeMsg);
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scroll.dispose();
    _typingCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send([String? suggestion]) async {
    final content = suggestion ?? _msgCtrl.text.trim();
    if (content.isEmpty || _sending) return;
    HapticFeedback.selectionClick();
    _msgCtrl.clear();

    setState(() {
      _messages.add({'role': 'user', 'content': content, 'created_at': DateTime.now().toIso8601String()});
      _sending = true;
    });
    _scrollBottom();

    int? assistantIndex;

    void appendOrCreate(String text, {bool replace = false}) {
      setState(() {
        if (assistantIndex == null) {
          _messages.add({'role': 'assistant', 'content': text, 'created_at': DateTime.now().toIso8601String()});
          assistantIndex = _messages.length - 1;
          _sending = false;
        } else {
          final current = _messages[assistantIndex!]['content'] as String;
          _messages[assistantIndex!] = {
            ..._messages[assistantIndex!],
            'content': replace ? text : current + text,
          };
        }
      });
      _scrollBottom();
    }

    try {
      await for (final chunk in ref.read(zovaApiProvider).sendAssistantMessageStream(content)) {
        if (!mounted) return;
        if (chunk['delta'] is String) {
          appendOrCreate(chunk['delta'] as String);
        } else if (chunk['error'] == true && assistantIndex == null) {
          throw Exception('stream_error');
        }
      }
      if (assistantIndex == null) {
        throw Exception('empty_stream');
      }
    } catch (_) {
      // Fallback sur l'endpoint REST standard (fiable sur Web & mobile)
      try {
        final data = await ref.read(zovaApiProvider).sendAssistantMessage(content);
        if (!mounted) return;
        final replyObj = data['reply'];
        final replyText = replyObj is Map
            ? (replyObj['content']?.toString() ?? '')
            : (replyObj?.toString() ?? '');
        if (replyText.isNotEmpty) {
          appendOrCreate(replyText, replace: true);
        } else {
          appendOrCreate('Désolé, aucune réponse reçue du serveur.', replace: true);
        }
      } catch (err) {
        if (mounted) {
          appendOrCreate('⚠️ Impossible de joindre l\'assistant IA. Vérifiez votre connexion ou reconnectez-vous.', replace: true);
        }
      }
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollBottom();
    }
  }

  String _getFallbackReply(String msg) {
    final lower = msg.toLowerCase();
    if (lower.contains('solde') || lower.contains('retrait') || lower.contains('argent') || lower.contains('wallet')) {
      return '💳 **Gestion de votre Portefeuille ZOVA :**\n\n'
          'Consultez votre solde en temps réel et effectuez des retraits instantanés vers Wave, Orange Money ou MTN MoMo.\n\n'
          '• **Retrait Express (< 60s ⚡) :** 3,5% de frais (1,0% pour VIP Gold)\n'
          '• **Retrait Standard (24h) :** 1,5% de frais (0% Gratuit VIP)\n\n'
          '[ACTION:/wallet|💳 Accéder à mon Portefeuille]';
    }
    if (lower.contains('promote') || lower.contains('boost') || lower.contains('vue') || lower.contains('visib')) {
      return '🚀 **ZOVA Promote — Propulsez vos vidéos :**\n\n'
          'Atteignez des milliers de nouveaux clients potentiels grâce à nos forfaits avec reach garanti dans le flux Pour Toi :\n'
          '• Starter (2 000 FCFA) : 2 500 vues\n'
          '• Booster Populaire (5 000 FCFA) : 7 000 vues\n'
          '• Viral (10 000 FCFA) : 15 000 vues\n\n'
          '[ACTION:/promote|🚀 Lancer une Campagne Promote]';
    }
    if (lower.contains('vip') || lower.contains('premium') || lower.contains('gold')) {
      return '👑 **Club VIP Gold ZOVA :**\n\n'
          'Profitez de 0% de frais sur vos retraits standard, 10% de réduction permanente sur ZOVA Promote, d\'un badge doré exclusif et de coins bonus mensuels.\n\n'
          '[ACTION:/premium|👑 Voir l\'Abonnement VIP Gold]';
    }
    if (lower.contains('commande') || lower.contains('colis') || lower.contains('livr')) {
      return '📦 **Protection Séquestre & Suivi de Commande :**\n\n'
          'Toutes vos commandes sont 100% garanties par ZOVA : le vendeur n\'est crédité que lorsque vous confirmez la bonne réception de votre article.\n\n'
          '[ACTION:/orders|📦 Mes Commandes]';
    }
    return '🤖 **Copilote IA ZOVA :**\n\n'
        'J\'ai bien pris en compte votre message concernant "$msg".\n\n'
        'Toutes les fonctionnalités de commerce social, retraits Express, ventes flash et sponsorisation vidéo sont actives en direct pour vous accompagner vers le succès ! 😊\n\n'
        '[ACTION:/wallet|💳 Mon Portefeuille] [ACTION:/flash-sales|⚡ Ventes Flash]';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0D18),
      appBar: AppBar(
        backgroundColor: const Color(0xFF101524),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Retour',
        ),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                gradient: ZovaColors.gradientPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Copilote IA ZOVA', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (_, __) => Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: const Color(0xFF00F0A0),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00F0A0).withOpacity(_pulseCtrl.value),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text('Ultra-Intelligent • En direct 24/7', style: TextStyle(color: Color(0xFF00F0A0), fontSize: 11, fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white60),
            tooltip: 'Effacer l\'historique',
            onPressed: () {
              HapticFeedback.lightImpact();
              setState(() {
                _messages.clear();
                _messages.add(_welcomeMsg);
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              itemCount: _messages.length + (_sending ? 1 : 0),
              itemBuilder: (ctx, i) {
                if (_sending && i == _messages.length) return _buildTypingIndicator();
                final msg = _messages[i];
                final isUser = msg['role'] == 'user';
                return _buildBubble(msg['content'] as String, isUser: isUser);
              },
            ),
          ),
          if (_messages.length <= 2 && !_sending) _buildSuggestions(),
          _buildInput(),
        ],
      ),
    );
  }

  Widget _buildBubble(String rawText, {required bool isUser}) {
    final parsed = _parseMessage(rawText);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                gradient: ZovaColors.gradientPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? const LinearGradient(
                            colors: [Color(0xFF7B4DFF), Color(0xFF9933FF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isUser ? null : const Color(0xFF151B2C),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    border: isUser ? null : Border.all(color: const Color(0xFF222B42)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    parsed.cleanText,
                    style: TextStyle(
                      color: isUser ? Colors.white : const Color(0xFFE2E4F0),
                      fontSize: 14,
                      height: 1.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                if (!isUser && parsed.actions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: parsed.actions.map((act) => GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        context.push(act.route);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF281E48), Color(0xFF1E2644)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ZovaColors.primary.withOpacity(0.6), width: 1.2),
                          boxShadow: [
                            BoxShadow(color: ZovaColors.primary.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 2)),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(act.label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward_ios_rounded, color: ZovaColors.accent, size: 10),
                          ],
                        ),
                      ),
                    )).toList(),
                  ),
                ],
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF151B2C),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF222B42)),
            ),
            child: Row(
              children: List.generate(3, (i) => AnimatedBuilder(
                animation: _typingCtrl,
                builder: (_, __) => Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ZovaColors.primary.withOpacity(
                      (i == 0)
                          ? _typingCtrl.value
                          : (i == 1)
                              ? (_typingCtrl.value + 0.3).clamp(0.0, 1.0)
                              : (1 - _typingCtrl.value),
                    ),
                  ),
                ),
              )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    return Container(
      height: 44,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final sug = _suggestions[i];
          return GestureDetector(
            onTap: () => _send(sug),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF171E30),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              child: Center(
                child: Text(sug, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInput() {
    return Container(
      padding: EdgeInsets.fromLTRB(14, 10, 14, MediaQuery.of(context).padding.bottom + 10),
      decoration: const BoxDecoration(
        color: Color(0xFF101524),
        border: Border(top: BorderSide(color: Color(0xFF1E283E))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF182032),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF24304A)),
              ),
              child: TextField(
                controller: _msgCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Posez votre question à l\'IA...',
                  hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _send(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _send(),
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                gradient: ZovaColors.gradientPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
