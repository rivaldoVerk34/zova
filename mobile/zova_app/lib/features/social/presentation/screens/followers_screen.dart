import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class FollowersScreen extends ConsumerStatefulWidget {
  final String userId;
  final String username;
  final bool showFollowing;
  const FollowersScreen({super.key, required this.userId, required this.username, this.showFollowing = false});
  @override ConsumerState<FollowersScreen> createState() => _FollowersScreenState();
}

class _FollowersScreenState extends ConsumerState<FollowersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<dynamic> _followers = [];
  List<dynamic> _following = [];
  bool _loadingFollowers = true;
  bool _loadingFollowing = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this, initialIndex: widget.showFollowing ? 1 : 0);
    _loadFollowers();
    _loadFollowing();
  }

  @override
  void dispose() { _tabCtrl.dispose(); super.dispose(); }

  Future<void> _loadFollowers() async {
    try {
      final data = await ref.read(zovaApiProvider).getFollowers(widget.userId);
      if (mounted) setState(() { _followers = data; _loadingFollowers = false; });
    } catch (_) { if (mounted) setState(() => _loadingFollowers = false); }
  }

  Future<void> _loadFollowing() async {
    try {
      final data = await ref.read(zovaApiProvider).getFollowing(widget.userId);
      if (mounted) setState(() { _following = data; _loadingFollowing = false; });
    } catch (_) { if (mounted) setState(() => _loadingFollowing = false); }
  }

  Future<void> _toggleFollow(Map<String,dynamic> user, bool isFollowing) async {
    try {
      final api = ref.read(zovaApiProvider);
      if (isFollowing) {
        await api.unfollow(user['id'] as String);
      } else {
        await api.follow(user['id'] as String);
      }
      // Mettre à jour l'état local
      setState(() {
        user['_is_following'] = !isFollowing;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Action impossible. Réessaie.'),
          backgroundColor: ZovaColors.error,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      body: Column(children: [
        // Header
        Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 8, left: 16, right: 16, bottom: 0),
          decoration: const BoxDecoration(color: ZovaColors.bg2, border: Border(bottom: BorderSide(color: ZovaColors.bg4))),
          child: Column(children: [
            Row(children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(width: 40, height: 40,
                  decoration: BoxDecoration(color: ZovaColors.bg3, borderRadius: BorderRadius.circular(12), border: Border.all(color: ZovaColors.bg4)),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18)),
              ),
              const SizedBox(width: 14),
              Text('@${widget.username}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
            ]),
            const SizedBox(height: 12),
            TabBar(
              controller: _tabCtrl,
              indicatorColor: ZovaColors.primary,
              indicatorWeight: 2,
              labelColor: Colors.white,
              unselectedLabelColor: ZovaColors.text3Dark,
              labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              tabs: [
                Tab(text: 'Abonnés (${_followers.length})'),
                Tab(text: 'Abonnements (${_following.length})'),
              ],
            ),
          ]),
        ),

        Expanded(child: TabBarView(controller: _tabCtrl, children: [
          // Abonnés
          _UserList(
            users: _followers,
            loading: _loadingFollowers,
            emptyText: 'Aucun abonné pour l\'instant',
            emptyEmoji: '👥',
            onToggleFollow: _toggleFollow,
          ),
          // Abonnements
          _UserList(
            users: _following,
            loading: _loadingFollowing,
            emptyText: 'Ne suit personne encore',
            emptyEmoji: '🔍',
            onToggleFollow: _toggleFollow,
          ),
        ])),
      ]),
    );
  }
}

// ── Liste utilisateurs ────────────────────────────────────────
class _UserList extends StatelessWidget {
  final List<dynamic> users;
  final bool loading;
  final String emptyText, emptyEmoji;
  final Function(Map<String,dynamic>, bool) onToggleFollow;

  const _UserList({
    required this.users, required this.loading,
    required this.emptyText, required this.emptyEmoji,
    required this.onToggleFollow,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2));
    if (users.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(emptyEmoji, style: const TextStyle(fontSize: 48)),
      const SizedBox(height: 16),
      Text(emptyText, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
    ]));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: users.length,
      itemBuilder: (_, i) => _UserTile(
        user: users[i] as Map<String,dynamic>,
        onToggleFollow: onToggleFollow,
      ),
    );
  }
}

// ── Tuile utilisateur ─────────────────────────────────────────
class _UserTile extends StatefulWidget {
  final Map<String,dynamic> user;
  final Function(Map<String,dynamic>, bool) onToggleFollow;
  const _UserTile({required this.user, required this.onToggleFollow});
  @override State<_UserTile> createState() => _UserTileState();
}

class _UserTileState extends State<_UserTile> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final user       = widget.user;
    final username   = user['username']        as String? ?? 'user';
    final followers  = int.tryParse(user['followers_count']?.toString() ?? '0') ?? 0;
    final isVerified = user['is_verified']     as bool?   ?? false;
    final isFollowing = user['_is_following']  as bool?   ?? false;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: ZovaColors.bg2, borderRadius: BorderRadius.circular(16), border: Border.all(color: ZovaColors.bg4)),
        child: Row(children: [
          // Avatar
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.1), width: 1.5)),
            child: Center(child: Text(username[0].toUpperCase(),
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Syne'))),
          ),
          const SizedBox(width: 12),

          // Infos
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('@$username', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
              if (isVerified) ...[
                const SizedBox(width: 4),
                const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 14),
              ],
            ]),
            const SizedBox(height: 3),
            Text('${_formatNum(followers)} abonnés',
              style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
          ])),

          // Bouton suivre
          GestureDetector(
            onTap: _loading ? null : () async {
              setState(() => _loading = true);
              await widget.onToggleFollow(user, isFollowing);
              if (mounted) setState(() => _loading = false);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                gradient: isFollowing ? null : ZovaColors.gradientPrimary,
                color: isFollowing ? Colors.transparent : null,
                borderRadius: BorderRadius.circular(20),
                border: isFollowing ? Border.all(color: ZovaColors.bg4, width: 1.5) : null,
              ),
              child: _loading
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text(
                    isFollowing ? 'Abonné ✓' : 'Suivre',
                    style: TextStyle(
                      color: isFollowing ? ZovaColors.text2Dark : Colors.white,
                      fontSize: 13, fontWeight: FontWeight.w600,
                    ),
                  ),
            ),
          ),
        ]),
      ),
    );
  }

  String _formatNum(int n) {
    if (n >= 1000000) return '${(n/1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n/1000).toStringAsFixed(1)}K';
    return '$n';
  }
}
