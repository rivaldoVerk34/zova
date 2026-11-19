import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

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

  static const _welcomeMsg = {
    'role': 'assistant',
    'content': 'Bonjour ! 👋 Je suis l\'Assistant IA ZOVA.\n\nJe peux vous aider à :\n• 💰 Tontines & épargne collective\n• 🔨 Enchères en direct\n• 🛍️ Vente & Commerce\n• 📦 Commandes & Livraisons\n• 💳 Paiements & Portefeuille\n• 🔴 Live Streaming\n• ❤️ Dons & Impact\n• 🌟 Programme Ambassadeur\n\nComment puis-je vous aider aujourd\'hui ?',
    'created_at': '',
  };

  static const List<String> _suggestions = [
    'Comment fonctionne la Tontine ?',
    'Je veux participer à une enchère',
    'Comment vendre mes produits ?',
    'Aide sur ma commande',
  ];

  @override
  void initState() {
    super.initState();
    _typingCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
    _messages.add(_welcomeMsg);
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scroll.dispose();
    _typingCtrl.dispose();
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
          _sending = false; // la bulle qui grandit remplace l'indicateur "en train d'écrire"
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
        } else if (chunk['error'] == true) {
          appendOrCreate(_getFallbackReply(content), replace: true);
        }
      }
    } catch (_) {
      if (mounted) appendOrCreate(_getFallbackReply(content), replace: true);
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollBottom();
    }
  }

  String _getFallbackReply(String msg) {
    final lower = msg.toLowerCase();
    // Salutations
    if (lower.contains('bonjour') || lower.contains('salut') || lower.contains('hello') || lower.contains('bonsoir') || lower.contains('hi')) {
      return '👋 Bonjour ! Je suis l\'Assistant IA ZOVA, disponible 24h/24. Je peux vous aider sur les Tontines, Enchères, Commandes, Ventes, Paiements et plus encore. Qu\'est-ce que je peux faire pour vous ?';
    }
    // Tontine
    if (lower.contains('tontine') || lower.contains('épargne') || lower.contains('cagnotte') || lower.contains('cotis') || lower.contains('4x')) {
      return '💰 Tontine ZOVA — Épargne collective :\n\n• Rejoins ou crée un groupe de 5 à 20 personnes\n• Chaque membre cotise la même somme chaque semaine\n• À tour de rôle, chacun reçoit la cagnotte complète\n• Payer en 4x sans frais sur tous tes achats\n• Accès : Découvrir › Tontine\n\nTu veux créer ou rejoindre un groupe ?';
    }
    // Enchères
    if (lower.contains('encher') || lower.contains('bid') || lower.contains('auction') || lower.contains('mise') || lower.contains('encheri')) {
      return '🔨 Enchères ZOVA — Achète en live :\n\n• Enchères en temps réel sur des produits exclusifs\n• Timer visible — tu vois si quelqu\'un te dépasse\n• Paiement sécurisé via Séquestre QR si tu gagnes\n• Livraison garantie ou remboursement intégral\n• Accès : Découvrir › Enchères\n\nTu veux voir les enchères en cours ?';
    }
    // Live
    if (lower.contains('live') || lower.contains('stream') || lower.contains('direct') || lower.contains('diffus')) {
      return '🔴 Live Streaming ZOVA :\n\n• Lance ton Live depuis le bouton ➕ › "Go Live"\n• Vends tes produits en direct, les viewers achètent sans quitter le stream\n• Monétise via dons, ventes et abonnements premium\n• Les replays restent disponibles 7 jours\n• Accès : Découvrir › Live\n\nVeux-tu démarrer un Live ou regarder des Lives en cours ?';
    }
    // Vente / Produits
    if (lower.contains('vend') || lower.contains('produit') || lower.contains('boutique') || lower.contains('sell') || lower.contains('creer') || lower.contains('créer') || lower.contains('public')) {
      return '🛍️ Vendre sur ZOVA :\n\n1. Dashboard Créateur › "Ajouter un produit"\n2. Photo, description, prix, stock\n3. Tag le produit dans tes vidéos\n4. Les abonnés achètent en 1 tap en regardant\n\nCommission ZOVA : seulement 5%\nLivraison via Points Relais Quartier\n\nTu veux commencer à vendre ?';
    }
    // Commandes / Livraison
    if (lower.contains('commande') || lower.contains('livraison') || lower.contains('colis') || lower.contains('recr') || lower.contains('livr') || lower.contains('suivi')) {
      return '📦 Suivi de commande :\n\n• Profil › Mes Commandes — toutes tes commandes\n• Statuts : En attente › Confirmé › Expédié › Livré\n• Livraison 1 à 5 jours selon ta ville\n• Points Relais Quartier disponibles partout\n• Problème ? Bouton "Litige" dans la commande\n\nTu as un numéro de commande spécifique ?';
    }
    // Paiement / Wallet
    if (lower.contains('paie') || lower.contains('wallet') || lower.contains('portef') || lower.contains('argent') || lower.contains('retrait') || lower.contains('money') || lower.contains('fcfa')) {
      return '💳 Paiements ZOVA :\n\n• Mobile Money (MTN, Orange, Wave) accepté\n• Carte Visa/Mastercard et virement bancaire\n• Retrait minimum : 5 000 FCFA (délai 24-48h)\n• Tontine 4x : étale tes achats sans frais\n• Accès : Découvrir › Portefeuille\n\nTu veux effectuer un retrait ou un dépôt ?';
    }
    // Profil / Compte / Modifier
    if (lower.contains('profil') || lower.contains('modifier') || lower.contains('changer') || lower.contains('nom') || lower.contains('photo') || lower.contains('bio') || lower.contains('username')) {
      return '👤 Modifier ton profil :\n\n• Photo de profil : tape sur ta photo dans l\'onglet Profil\n• Nom, Bio, Site web : Profil › bouton "Modifier"\n• Username : Paramètres › Compte › Changer username\n• Email : Paramètres › Sécurité › Changer email\n• Mot de passe : Paramètres › Sécurité\n\nQue veux-tu modifier exactement ?';
    }
    // Don / Charité / Impact
    if (lower.contains('don') || lower.contains('charit') || lower.contains('associati') || lower.contains('impact') || lower.contains('cause') || lower.contains('solidar')) {
      return '❤️ Dons & Impact ZOVA :\n\n• Soutiens des associations locales directement\n• Pendant un Live, active les "Dons" pour tes viewers\n• Les associations vérifiées reçoivent 100% des dons\n• ZOVA ne prend aucune commission sur les dons\n• Accès : Découvrir › Dons\n\nTu veux soutenir une cause ou en créer une ?';
    }
    // Ambassadeur / Parrainage
    if (lower.contains('ambassador') || lower.contains('ambassad') || lower.contains('parrain') || lower.contains('referral') || lower.contains('code') || lower.contains('commission')) {
      return '🌟 Programme Ambassadeur ZOVA :\n\n• Partage ton code unique avec tes contacts\n• Gagne 10% sur leurs premiers achats\n• Paliers : Bronze › Argent › Or › Diamant\n• Niveau Diamant = 20% de commission permanente\n• Paiement mensuel sur ton Portefeuille ZOVA\n• Accès : Découvrir › Ambassadeur\n\nTu veux devenir Ambassadeur ?';
    }
    // Flash Sales
    if (lower.contains('flash') || lower.contains('promo') || lower.contains('solde') || lower.contains('réduction') || lower.contains('offre')) {
      return '⚡ Flash Sales ZOVA :\n\n• Offres à -30% jusqu\'à -80% pendant 24h max\n• Nouveaux deals chaque jour à 12h et 20h\n• Stock limité — premier arrivé, premier servi\n• Active les alertes sur les produits qui t\'intéressent\n• Accès : Découvrir › Flash Sales\n\nTu veux être notifié des prochaines offres ?';
    }
    // Créateur / Dashboard
    if (lower.contains('créateur') || lower.contains('creator') || lower.contains('dashboard') || lower.contains('statistique') || lower.contains('revenu') || lower.contains('analytic')) {
      return '📊 Dashboard Créateur :\n\n• Vues, Likes, Commentaires en temps réel\n• Revenus du mois : ventes + Lives + pourboires\n• Meilleure heure de publication pour ton audience\n• Taux de conversion de tes vidéos shoppables\n• Factures téléchargeables\n• Accès : Profil › Tableau de bord\n\nVeux-tu devenir Créateur ? (Minimum 100 abonnés requis)';
    }
    // Sécurité / Connexion / MDP
    if (lower.contains('connexion') || lower.contains('mot de passe') || lower.contains('oublié') || lower.contains('inscri') || lower.contains('connect') || lower.contains('sécur') || lower.contains('2fa')) {
      return '🔐 Sécurité du compte :\n\n• Mot de passe oublié → Connexion › "Mot de passe oublié"\n• Code OTP envoyé par email ou SMS (valable 10 min)\n• Double authentification (2FA) → Paramètres › Sécurité\n• Sessions actives : voir et supprimer les appareils connectés\n• Si toujours bloqué : support@zova.app\n\nTu veux réinitialiser ton mot de passe ?';
    }
    // Notifications
    if (lower.contains('notif') || lower.contains('alerte') || lower.contains('push') || lower.contains('spam')) {
      return '🔔 Notifications ZOVA :\n\n• Paramètres › Notifications pour tout personnaliser\n• Active/désactive : Likes, Commentaires, Abonnés, Messages, Lives, Ventes\n• Notifications Push sur téléphone + Email\n• Mode "Ne pas déranger" disponible la nuit\n\nTu veux les activer ou les désactiver ?';
    }
    // Aide / Bug / Contact
    if (lower.contains('aide') || lower.contains('help') || lower.contains('problème') || lower.contains('bug') || lower.contains('contact') || lower.contains('support')) {
      return '🆘 Support ZOVA :\n\n• Centre d\'aide : Paramètres › Centre d\'aide\n• Signaler un bug : Paramètres › Signaler un problème\n• Email : support@zova.app\n• WhatsApp disponible 8h–22h (heure de Kinshasa)\n• Délai de réponse : moins de 2h en semaine\n\nDécris ton problème en détail, je t\'aide directement ici !';
    }
    // Réponse générique intelligente
    return '🤖 Bonne question sur "$msg" !\n\nJe couvre tous les sujets ZOVA :\n\n• 💰 Tontines & épargne\n• 🔨 Enchères\n• 🛍️ Vente & Commerce\n• 📦 Commandes & Livraisons\n• 💳 Paiements & Portefeuille\n• 🔴 Live Streaming\n• ❤️ Dons & Impact\n• 🌟 Ambassadeur\n• 🔐 Sécurité & Compte\n\nReformule ta question ou choisis un sujet ci-dessus 😊';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080C14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1220),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Retour',
        ),
        title: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: const BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Assistant ZOVA', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
            Text('IA • Disponible 24h/24', style: TextStyle(color: Color(0xFF00E5A0), fontSize: 11, fontWeight: FontWeight.w500)),
          ]),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF6B6B8A)),
            tooltip: 'Effacer la conversation',
            onPressed: () {
              setState(() {
                _messages.clear();
                _messages.add(_welcomeMsg);
              });
            },
          ),
        ],
      ),
      body: Column(children: [
        Expanded(child: ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          itemCount: _messages.length + (_sending ? 1 : 0),
          itemBuilder: (ctx, i) {
            if (_sending && i == _messages.length) return _buildTypingIndicator();
            final msg = _messages[i];
            final isUser = msg['role'] == 'user';
            return _buildBubble(msg['content'] as String, isUser: isUser);
          },
        )),
        if (_messages.length <= 2 && !_sending) _buildSuggestions(),
        _buildInput(),
      ]),
    );
  }

  Widget _buildBubble(String text, {required bool isUser}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 30, height: 30,
              decoration: const BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 15),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            decoration: BoxDecoration(
              gradient: isUser ? ZovaColors.gradientPrimary : null,
              color: isUser ? null : const Color(0xFF141B2A),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isUser ? 16 : 4),
                bottomRight: Radius.circular(isUser ? 4 : 16),
              ),
              border: isUser ? null : Border.all(color: const Color(0xFF1E2A3A)),
            ),
            child: Text(text, style: TextStyle(
              color: isUser ? Colors.white : const Color(0xFFD0D0E8),
              fontSize: 14, height: 1.55,
            )),
          )),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Container(
          width: 30, height: 30,
          decoration: const BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 15),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF141B2A), borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF1E2A3A)),
          ),
          child: Row(children: List.generate(3, (i) => AnimatedBuilder(
            animation: _typingCtrl,
            builder: (_, __) => Container(
              width: 6, height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ZovaColors.primary.withOpacity(
                  (i == 0) ? _typingCtrl.value : (i == 1) ? (_typingCtrl.value + 0.3).clamp(0.0, 1.0) : (1 - _typingCtrl.value),
                ),
              ),
            ),
          ))),
        ),
      ]),
    );
  }

  Widget _buildSuggestions() {
    return Container(
      height: 46,
      margin: const EdgeInsets.only(bottom: 4),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => _send(_suggestions[i]),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: ZovaColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ZovaColors.primary.withOpacity(0.3)),
            ),
            child: Text(_suggestions[i], style: const TextStyle(color: ZovaColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
    );
  }

  Widget _buildInput() {
    return Container(
      padding: EdgeInsets.fromLTRB(14, 10, 14, 10 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: Color(0xFF0D1220),
        border: Border(top: BorderSide(color: Color(0xFF1A2234))),
      ),
      child: Row(children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF141B2A),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF1E2A3A)),
            ),
            child: TextField(
              controller: _msgCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              maxLines: 3,
              minLines: 1,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(
                hintText: 'Posez votre question...',
                hintStyle: TextStyle(color: Color(0xFF5A5A7A)),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: _sending ? null : _send,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 46, height: 46,
            decoration: BoxDecoration(
              gradient: _sending ? null : ZovaColors.gradientPrimary,
              color: _sending ? const Color(0xFF1E2A3A) : null,
              shape: BoxShape.circle,
              boxShadow: _sending ? null : [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 12)],
            ),
            child: _sending
              ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2))
              : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
          ),
        ),
      ]),
    );
  }
}
