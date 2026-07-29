import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import 'chat_screen.dart';
import 'assistant_chat_screen.dart';

class MessagesScreen extends ConsumerStatefulWidget {
  const MessagesScreen({super.key});
  @override ConsumerState<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends ConsumerState<MessagesScreen> {
  List<dynamic> _conversations = [];
  List<dynamic> _filtered      = [];
  bool   _loading  = true;
  String _query    = '';
  final  _searchCtrl  = TextEditingController();
  final  _searchFocus = FocusNode();
  bool   _searching   = false;

  @override
  void initState() {
    super.initState();
    _load();
    _searchFocus.addListener(() => setState(() => _searching = _searchFocus.hasFocus));
  }

  @override
  void dispose() { _searchCtrl.dispose(); _searchFocus.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final data = await ref.read(zovaApiProvider).getConversations();
      if (mounted) setState(() {
        _conversations = data;
        _filtered      = data;
        _loading       = false;
      });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  void _onSearch(String q) {
    setState(() {
      _query    = q;
      _filtered = q.isEmpty ? _conversations : _conversations.where((c) {
        final u = (c as Map<String,dynamic>)['other_username'] as String? ?? '';
        return u.toLowerCase().contains(q.toLowerCase());
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: Column(children: [
        _buildHeader(),
        _buildSearch(),
        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2))
          : (_filtered.isEmpty && _query.isNotEmpty) ? _buildEmpty() : _buildList()),
      ]),
    );
  }

  Widget _buildHeader() => Container(
    padding: EdgeInsets.only(
      top: MediaQuery.of(context).padding.top + 12,
      left: 20, right: 20, bottom: 16),
    child: Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ShaderMask(
          shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
          child: const Text('Messages', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800,
            color: Colors.white, fontFamily: 'Syne', letterSpacing: -1)),
        ),
        Text('${_conversations.length} conversation${_conversations.length != 1 ? 's' : ''}',
          style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
      ]),
      const Spacer(),
      GestureDetector(
        onTap: () => _showNewMessage(),
        child: Container(width: 42, height: 42,
          decoration: BoxDecoration(
            gradient: ZovaColors.gradientPrimary,
            borderRadius: BorderRadius.circular(13),
            boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: const Icon(Icons.edit_rounded, color: Colors.white, size: 20)),
      ),
    ]),
  );

  Widget _buildSearch() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 46,
      decoration: BoxDecoration(
        color: _searching ? const Color(0xFF14141E) : const Color(0xFF0E0E18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _searching ? ZovaColors.primary.withOpacity(0.5) : const Color(0xFF1e1e2e)),
        boxShadow: _searching ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.1), blurRadius: 12)] : [],
      ),
      child: Row(children: [
        const SizedBox(width: 12),
        Icon(Icons.search_rounded, color: _searching ? ZovaColors.primary : ZovaColors.text3Dark, size: 18),
        const SizedBox(width: 8),
        Expanded(child: TextField(
          controller: _searchCtrl, focusNode: _searchFocus, onChanged: _onSearch,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Rechercher une conversation...',
            hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 14),
            border: InputBorder.none, contentPadding: EdgeInsets.zero,
          ),
        )),
        if (_query.isNotEmpty) GestureDetector(
          onTap: () { _searchCtrl.clear(); _onSearch(''); _searchFocus.unfocus(); },
          child: Padding(padding: const EdgeInsets.all(10),
            child: Icon(Icons.close_rounded, color: ZovaColors.text3Dark, size: 16)),
        ),
      ]),
    ),
  );

  Widget _buildList() => RefreshIndicator(
    onRefresh: _load, color: ZovaColors.primary, backgroundColor: ZovaColors.bg2,
    child: ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
      itemCount: _filtered.length + (_query.isEmpty ? 1 : 0),
      itemBuilder: (_, i) {
        if (_query.isEmpty && i == 0) {
          return _AssistantTile(onTap: () async {
            final result = await ref.read(zovaApiProvider).getAssistantConversationId();
            final convId = result['conversationId'] as String?;
            if (convId != null && mounted) {
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => AssistantChatScreen(conversationId: convId)));
            }
          });
        }
        final index = _query.isEmpty ? i - 1 : i;
        return _ConvCard(
          conv: _filtered[index] as Map<String,dynamic>,
          onTap: (convId, otherId, username, verified) => Navigator.push(
            context, MaterialPageRoute(builder: (_) => ChatScreen(
              conversationId: convId, otherUserId: otherId,
              otherUsername: username, otherVerified: verified,
            ))).then((_) => _load()),
        );
      },
    ),
  );

  Widget _buildEmpty() => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Container(width: 100, height: 100,
      decoration: BoxDecoration(
        color: ZovaColors.primary.withOpacity(0.08), shape: BoxShape.circle,
        border: Border.all(color: ZovaColors.primary.withOpacity(0.2)),
      ),
      child: const Center(child: Text('💬', style: TextStyle(fontSize: 44)))),
    const SizedBox(height: 20),
    const Text('Aucune conversation', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
    const SizedBox(height: 8),
    Text(_query.isEmpty ? 'Démarre une conversation !' : 'Aucun résultat pour "$_query"',
      style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
    if (_query.isEmpty) ...[
      const SizedBox(height: 24),
      GestureDetector(
        onTap: _showNewMessage,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))]),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.edit_rounded, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('Nouveau message', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    ],
  ]));

  void _showNewMessage() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(color: Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        padding: EdgeInsets.fromLTRB(24, 12, 24, MediaQuery.of(context).viewInsets.bottom + 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: ZovaColors.bg4, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Row(children: [
            const Text('Nouveau message', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
            const Spacer(),
            GestureDetector(onTap: () => Navigator.pop(context),
              child: Container(width: 32, height: 32, decoration: BoxDecoration(color: ZovaColors.bg3, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 16))),
          ]),
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(color: ZovaColors.bg3, borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ZovaColors.bg4)),
            child: TextField(
              controller: ctrl, autofocus: true,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Rechercher un utilisateur...', hintStyle: TextStyle(color: ZovaColors.text3Dark),
                prefixIcon: const Icon(Icons.search_rounded, color: ZovaColors.text2Dark, size: 20),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: double.infinity, height: 52,
              decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 6))]),
              child: const Center(child: Text('Continuer', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)))),
          ),
        ]),
      ),
    );
  }
}

// ── Conversation Card ─────────────────────────────────────────
class _ConvCard extends StatelessWidget {
  final Map<String,dynamic> conv;
  final void Function(String, String, String, bool) onTap;
  const _ConvCard({required this.conv, required this.onTap});

  String _formatTime(String iso) {
    if (iso.isEmpty) return '';
    try {
      final date = DateTime.parse(iso);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 1)  return 'maintenant';
      if (diff.inMinutes < 60) return '${diff.inMinutes}min';
      if (diff.inHours < 24)   return '${diff.inHours}h';
      if (diff.inDays < 7)     return '${diff.inDays}j';
      return '${date.day}/${date.month}';
    } catch (_) { return ''; }
  }

  @override
  Widget build(BuildContext context) {
    final username = conv['other_username']  as String? ?? 'user';
    final lastMsg  = conv['last_message']    as String? ?? '';
    final unread   = int.tryParse(conv['unread_count']?.toString() ?? '0') ?? 0;
    final verified = conv['other_verified']  as bool?   ?? false;
    final time     = _formatTime(conv['last_message_at'] as String? ?? '');
    final otherId  = conv['other_user_id']   as String? ?? '';
    final convId   = conv['id']              as String? ?? '';
    final hasUnread = unread > 0;

    return GestureDetector(
      onTap: () => onTap(convId, otherId, username, verified),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: hasUnread ? ZovaColors.primary.withOpacity(0.06) : const Color(0xFF0E0E18),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: hasUnread ? ZovaColors.primary.withOpacity(0.25) : const Color(0xFF1e1e2e)),
        ),
        child: Row(children: [
          // Avatar
          Stack(children: [
            Container(width: 52, height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [ZovaColors.primary, ZovaColors.secondary]),
                shape: BoxShape.circle,
                boxShadow: hasUnread ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 8)] : [],
              ),
              child: Center(child: Text(username[0].toUpperCase(),
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne')))),
            if (verified) Positioned(bottom: 0, right: 0, child: Container(
              width: 17, height: 17,
              decoration: BoxDecoration(color: ZovaColors.primary, shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF06060E), width: 2)),
              child: const Icon(Icons.verified_rounded, color: Colors.white, size: 10))),
            // Online indicator
            Positioned(top: 2, right: 2, child: Container(
              width: 12, height: 12,
              decoration: BoxDecoration(
                color: ZovaColors.success, shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF06060E), width: 2)))),
          ]),

          const SizedBox(width: 14),

          // Content
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('@$username', style: TextStyle(
                color: Colors.white, fontSize: 15,
                fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w600)),
              if (verified) ...[
                const SizedBox(width: 4),
                const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 13),
              ],
              const Spacer(),
              Text(time, style: TextStyle(
                color: hasUnread ? ZovaColors.primary : ZovaColors.text3Dark,
                fontSize: 11, fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w400)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              Expanded(child: Text(
                lastMsg.isEmpty ? 'Démarrer la conversation...' : lastMsg,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: hasUnread ? Colors.white.withOpacity(0.85) : ZovaColors.text3Dark,
                  fontSize: 13, fontWeight: hasUnread ? FontWeight.w500 : FontWeight.w400,
                  fontStyle: lastMsg.isEmpty ? FontStyle.italic : FontStyle.normal,
                ))),
              if (hasUnread) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(10)),
                  child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700))),
              ],
            ]),
          ])),
        ]),
      ),
    );
  }
}

class _AssistantTile extends StatelessWidget {
  final VoidCallback onTap;
  const _AssistantTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(4, 4, 4, 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: [ZovaColors.primary.withOpacity(0.16), ZovaColors.secondary.withOpacity(0.08)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          border: Border.all(color: ZovaColors.primary.withOpacity(0.25)),
        ),
        child: Row(children: [
          Container(
            width: 48, height: 48,
            decoration: const BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Text('Assistant ZOVA', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                SizedBox(width: 6),
                Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 14),
              ]),
              const SizedBox(height: 2),
              Text("Toujours là pour t'aider", style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: ZovaColors.text3Dark),
        ]),
      ),
    );
  }
}
