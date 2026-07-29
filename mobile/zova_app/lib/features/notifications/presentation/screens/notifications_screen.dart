import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<dynamic> _all      = [];
  List<dynamic> _unread   = [];
  bool _loading           = true;
  int  _unreadCount       = 0;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() { _tabCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final data = await ref.read(zovaApiProvider).getNotifications();
      if (mounted) setState(() {
        _all        = data;
        _unread     = data.where((n) => n['is_read'] == false).toList();
        _unreadCount = _unread.length;
        _loading    = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ref.read(zovaApiProvider).markNotificationsRead();
      if (mounted) setState(() {
        for (final n in _all) { (n as Map<String,dynamic>)['is_read'] = true; }
        _unread      = [];
        _unreadCount = 0;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Impossible de marquer comme lues. Réessaie.'),
          backgroundColor: ZovaColors.error,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: Column(children: [

        // Header
        Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 12, left: 16, right: 16, bottom: 0),
          decoration: const BoxDecoration(color: const Color(0xFF0E0E18), border: Border(bottom: BorderSide(color: const Color(0xFF1e1e2e)))),
          child: Column(children: [
            Row(children: [
              ShaderMask(
                shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                child: const Text('Notifications', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Syne', letterSpacing: -1)),
              ),
              const Spacer(),
              if (_unreadCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
                  child: Text('$_unreadCount nouveau${_unreadCount > 1 ? 'x' : ''}',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 8),
              ],
              GestureDetector(
                onTap: _markAllRead,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF1e1e2e))),
                  child: const Text('Tout lire', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            TabBar(
              controller: _tabCtrl,
              indicatorColor: ZovaColors.primary,
              indicatorWeight: 2,
              labelColor: Colors.white,
              unselectedLabelColor: ZovaColors.text3Dark,
              labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              tabs: [
                Tab(text: 'Toutes (${_all.length})'),
                Tab(text: 'Non lues (${_unread.length})'),
              ],
            ),
          ]),
        ),

        // Contenu
        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2))
          : TabBarView(controller: _tabCtrl, children: [
              _NotifList(notifications: _all,    onRefresh: _load),
              _NotifList(notifications: _unread, onRefresh: _load, emptyText: '🎉 Tout est lu !'),
            ]),
        ),
      ]),
    );
  }
}

// ── Liste notifications ───────────────────────────────────────
class _NotifList extends StatelessWidget {
  final List<dynamic> notifications;
  final Future<void> Function() onRefresh;
  final String emptyText;

  const _NotifList({
    required this.notifications,
    required this.onRefresh,
    this.emptyText = 'Aucune notification',
  });

  @override
  Widget build(BuildContext context) {
    if (notifications.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('🔔', style: TextStyle(fontSize: 56)),
      const SizedBox(height: 16),
      Text(emptyText, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Text('Les notifications apparaîtront ici', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
    ]));

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: ZovaColors.primary,
      backgroundColor: const Color(0xFF0E0E18),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: notifications.length,
        itemBuilder: (_, i) => _NotifTile(notif: notifications[i] as Map<String,dynamic>),
      ),
    );
  }
}

// ── Tuile notification ────────────────────────────────────────
class _NotifTile extends StatelessWidget {
  final Map<String,dynamic> notif;
  const _NotifTile({required this.notif});

  @override
  Widget build(BuildContext context) {
    final type     = notif['type']       as String? ?? 'system';
    final title    = notif['title']      as String? ?? '';
    final body     = notif['body']       as String? ?? '';
    final isRead   = notif['is_read']    as bool?   ?? true;
    final actor    = notif['actor_username'] as String? ?? 'utilisateur';
    final time     = _formatTime(notif['created_at'] as String? ?? '');

    final info = _getTypeInfo(type);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isRead ? const Color(0xFF0E0E18) : (info['color'] as Color).withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRead ? const Color(0xFF1e1e2e) : (info['color'] as Color).withOpacity(0.3),
          width: isRead ? 1 : 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Icône type
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
              color: (info['color'] as Color).withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(color: (info['color'] as Color).withOpacity(0.3)),
            ),
            child: Center(child: Text(info['emoji'] as String, style: const TextStyle(fontSize: 22))),
          ),

          const SizedBox(width: 12),

          // Contenu
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Titre
            RichText(text: TextSpan(
              children: [
                TextSpan(text: '@$actor ', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                TextSpan(text: _getActionText(type), style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
              ],
            )),

            if (title.isNotEmpty && title != actor) ...[
              const SizedBox(height: 3),
              Text(title, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],

            if (body.isNotEmpty) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(8)),
                child: Text(body, style: const TextStyle(color: Colors.white, fontSize: 12, fontStyle: FontStyle.italic),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ],

            const SizedBox(height: 6),
            Text(time, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
          ])),

          // Badge non lu
          if (!isRead) Container(
            width: 8, height: 8, margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
          ),
        ]),
      ),
    );
  }

  Map<String,dynamic> _getTypeInfo(String type) {
    switch (type) {
      case 'like':        return {'emoji': '❤️', 'color': Colors.red};
      case 'comment':     return {'emoji': '💬', 'color': ZovaColors.accent};
      case 'follow':      return {'emoji': '👤', 'color': ZovaColors.primary};
      case 'sale':        return {'emoji': '🛍️', 'color': ZovaColors.success};
      case 'gift':        return {'emoji': '🎁', 'color': ZovaColors.gold};
      case 'live':        return {'emoji': '🔴', 'color': Colors.red};
      case 'mention':     return {'emoji': '📢', 'color': ZovaColors.secondary};
      case 'system':      return {'emoji': '⚡', 'color': ZovaColors.primary};
      default:            return {'emoji': '🔔', 'color': ZovaColors.primary};
    }
  }

  String _getActionText(String type) {
    switch (type) {
      case 'like':    return 'a aimé ta vidéo';
      case 'comment': return 'a commenté ta vidéo';
      case 'follow':  return 'a commencé à te suivre';
      case 'sale':    return 'a acheté ton produit';
      case 'gift':    return 't\'a envoyé un cadeau';
      case 'live':    return 'a démarré un live';
      case 'mention': return 't\'a mentionné';
      default:        return 'a interagi avec toi';
    }
  }

  String _formatTime(String isoDate) {
    if (isoDate.isEmpty) return '';
    try {
      final date = DateTime.parse(isoDate);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 1)  return 'À l\'instant';
      if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
      if (diff.inHours < 24)   return 'Il y a ${diff.inHours}h';
      if (diff.inDays < 7)     return 'Il y a ${diff.inDays}j';
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) { return ''; }
  }
}
