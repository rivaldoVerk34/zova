import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../trust/presentation/widgets/trust_badge.dart';
import '../../../../core/providers/auth_provider.dart';

class UserProfileScreen extends ConsumerStatefulWidget {
  final String userId;
  const UserProfileScreen({super.key, required this.userId});
  @override ConsumerState<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends ConsumerState<UserProfileScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  Map<String,dynamic>? _profile;
  List<dynamic> _videos = [];
  bool _loading    = true;
  bool _following  = false;
  bool _toggling   = false;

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
      final api = ref.read(zovaApiProvider);
      final results = await Future.wait([
        api.getUserProfile(widget.userId).catchError((_) => <String,dynamic>{}),
        api.isFollowing(widget.userId).catchError((_) => false),
      ]);
      final profile = results[0] as Map<String,dynamic>;
      final username = profile['username'] as String? ?? '';
      final videos = username.isNotEmpty
          ? await api.getUserVideos(username).catchError((_) => <dynamic>[])
          : <dynamic>[];
      if (mounted) setState(() {
        _profile   = profile;
        _following = results[1] as bool;
        _videos    = videos;
        _loading   = false;
      });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _toggleFollow() async {
    if (_toggling) return;
    setState(() => _toggling = true);
    try {
      final api = ref.read(zovaApiProvider);
      if (_following) {
        await api.unfollow(widget.userId);
      } else {
        await api.follow(widget.userId);
      }
      setState(() { _following = !_following; _toggling = false; });
    } catch (_) { if (mounted) setState(() => _toggling = false); }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authStateProvider);
    final isMe = me?.id == widget.userId;

    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2))
        : NestedScrollView(
            headerSliverBuilder: (_, __) => [
              SliverToBoxAdapter(child: _buildHeader(isMe)),
              SliverPersistentHeader(pinned: true, delegate: _TabDelegate(
                TabBar(
                  controller: _tabCtrl,
                  indicatorColor: ZovaColors.primary,
                  indicatorWeight: 2,
                  indicatorSize: TabBarIndicatorSize.label,
                  labelColor: Colors.white,
                  unselectedLabelColor: ZovaColors.text3Dark,
                  labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  dividerColor: const Color(0xFF1e1e2e),
                  tabs: const [
                    Tab(icon: Icon(Icons.grid_on_rounded, size: 20)),
                    Tab(icon: Icon(Icons.shopping_bag_outlined, size: 20)),
                  ],
                ),
              )),
            ],
            body: TabBarView(controller: _tabCtrl, children: [
              _VideosGrid(videos: _videos),
              _ShopEmpty(),
            ]),
          ),
    );
  }

  Widget _buildHeader(bool isMe) {
    final username  = _profile?['username']        as String? ?? '';
    final bio       = _profile?['bio']             as String? ?? '';
    final followers = int.tryParse(_profile?['followers_count']?.toString() ?? '0') ?? 0;
    final following = int.tryParse(_profile?['following_count']?.toString() ?? '0') ?? 0;
    final videos    = int.tryParse(_profile?['videos_count']?.toString()    ?? '0') ?? 0;
    final verified  = _profile?['is_verified']     as bool?   ?? false;
    final isCreator = _profile?['is_creator']      as bool?   ?? false;
    final avatar    = _profile?['avatar_url']      as String?;
    final top       = MediaQuery.of(context).padding.top;

    String _fmt(int n) {
      if (n >= 1000000) return '${(n/1000000).toStringAsFixed(1)}M';
      if (n >= 1000)    return '${(n/1000).toStringAsFixed(1)}K';
      return '$n';
    }

    return Container(
      color: const Color(0xFF06060E),
      child: Column(children: [
        // Cover + back
        Stack(children: [
          Container(height: 130 + top,
            decoration: const BoxDecoration(gradient: LinearGradient(
              colors: [Color(0xFF1a0533), Color(0xFF0d1a2e), Color(0xFF080810)],
              begin: Alignment.topLeft, end: Alignment.bottomRight))),
          Positioned(top: top + 12, left: 16, child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: 36, height: 36,
              decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white12)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16)))),
          Positioned(top: top + 12, right: 16, child: Container(width: 36, height: 36,
            decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white12)),
            child: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 20))),
          Positioned(bottom: -44, left: 16, child: Container(width: 88, height: 88,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFF06060E), width: 3),
              boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 16)]),
            child: ClipOval(child: avatar != null
              ? Image.network(avatar, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _avatarFallback(username))
              : _avatarFallback(username)))),
        ]),

        Padding(padding: const EdgeInsets.fromLTRB(16, 52, 16, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Nom + badges
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('@$username', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
                if (verified) ...[const SizedBox(width: 5), const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 17)],
                if (isCreator) ...[const SizedBox(width: 6), Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(8)),
                  child: const Text('Créateur', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)))],
              ]),
              TrustBadge(sellerId: widget.userId, showScore: true),
              const SizedBox(height: 6),
              if (bio.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(bio, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ])),
          ]),

          const SizedBox(height: 14),

          // Stats
          Row(children: [
            _Stat(_fmt(videos),    'Vidéos'),
            _divider(),
            _Stat(_fmt(followers), 'Abonnés'),
            _divider(),
            _Stat(_fmt(following), 'Abonnements'),
          ]),

          const SizedBox(height: 14),

          // Boutons
          if (!isMe) Row(children: [
            Expanded(child: GestureDetector(
              onTap: _toggling ? null : _toggleFollow,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 38,
                decoration: BoxDecoration(
                  gradient: _following ? null : ZovaColors.gradientPrimary,
                  color: _following ? const Color(0xFF131320) : null,
                  borderRadius: BorderRadius.circular(10),
                  border: _following ? Border.all(color: const Color(0xFF1e1e2e)) : null,
                  boxShadow: _following ? [] : [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 12, offset: const Offset(0,4))],
                ),
                child: Center(child: _toggling
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(_following ? 'Abonné ✓' : '+ Suivre',
                      style: TextStyle(color: _following ? ZovaColors.text2Dark : Colors.white, fontSize: 13, fontWeight: FontWeight.w700))),
              ),
            )),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {},
              child: Container(height: 38, padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF1e1e2e))),
                child: const Center(child: Text('Message', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)))),
            ),
            const SizedBox(width: 8),
            Container(width: 38, height: 38,
              decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF1e1e2e))),
              child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 18)),
          ]),
        ])),
        const SizedBox(height: 14),
      ]),
    );
  }

  Widget _avatarFallback(String username) => Container(
    decoration: const BoxDecoration(gradient: ZovaColors.gradientPrimary),
    child: Center(child: Text(username.isNotEmpty ? username[0].toUpperCase() : '?',
      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Syne'))));

  Widget _divider() => Container(width: 1, height: 28, color: const Color(0xFF1e1e2e), margin: const EdgeInsets.symmetric(horizontal: 16));
}

class _Stat extends StatelessWidget {
  final String value, label;
  const _Stat(this.value, this.label);
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
    const SizedBox(height: 2),
    Text(label, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
  ]);
}

class _TabDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tab;
  const _TabDelegate(this.tab);
  @override double get minExtent => tab.preferredSize.height;
  @override double get maxExtent => tab.preferredSize.height;
  @override bool shouldRebuild(_) => false;
  @override
  Widget build(_, __, ___) => Container(color: const Color(0xFF06060E), child: tab);
}

class _TrustTab extends StatelessWidget {
  final String sellerId;
  const _TrustTab({required this.sellerId});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: TrustScoreCard(sellerId: sellerId),
  );
}

class _VideosGrid extends StatelessWidget {
  final List<dynamic> videos;
  const _VideosGrid({required this.videos});

  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('🎬', style: TextStyle(fontSize: 48)),
      const SizedBox(height: 12),
      const Text('Aucune vidéo', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text('Ce créateur n\'a pas encore publié', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
    ]));

    return GridView.builder(
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 1, mainAxisSpacing: 1, childAspectRatio: 0.75),
      itemCount: videos.length,
      itemBuilder: (_, i) {
        final v     = videos[i] as Map<String,dynamic>;
        final thumb = v['thumbnail_url'] as String?;
        final views = int.tryParse(v['views_count']?.toString() ?? '0') ?? 0;
        return Stack(fit: StackFit.expand, children: [
          thumb != null
            ? Image.network(thumb, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fallback(i))
            : _fallback(i),
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            colors: [Colors.transparent, Color(0xAA000000)], begin: Alignment.topCenter, end: Alignment.bottomCenter))),
          Positioned(bottom: 5, left: 5, child: Row(children: [
            const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 13),
            Text(_fmt(views), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black, blurRadius: 4)])),
          ])),
        ]);
      },
    );
  }

  Widget _fallback(int i) {
    final grads = [[const Color(0xFF1a0533), const Color(0xFF0d1a2e)], [const Color(0xFF0d2a1a), const Color(0xFF1a1a0d)], [const Color(0xFF2a0d1a), const Color(0xFF1a0533)]];
    return Container(decoration: BoxDecoration(gradient: LinearGradient(colors: grads[i % 3], begin: Alignment.topLeft, end: Alignment.bottomRight)));
  }

  String _fmt(int n) => n >= 1000000 ? '${(n/1000000).toStringAsFixed(1)}M' : n >= 1000 ? '${(n/1000).toStringAsFixed(1)}K' : '$n';
}

class _ShopEmpty extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Text('🛍️', style: TextStyle(fontSize: 48)),
    const SizedBox(height: 12),
    const Text('Boutique vide', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
    const SizedBox(height: 4),
    Text('Aucun produit disponible', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
  ]));
}
