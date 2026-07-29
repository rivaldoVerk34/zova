import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:go_router/go_router.dart';
import 'package:zova_app/features/commerce/presentation/widgets/add_to_cart_sheet.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';


class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});
  @override ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _pageCtrl = PageController();
  List<Map<String,dynamic>> _videos = [];
  bool _loading = true;
  int  _current = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _load();
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final api = ref.read(zovaApiProvider);
      List<dynamic> data = [];
      try { data = await api.getFeed(); } catch (_) {}
      if (data.isEmpty) {
        try { data = await api.getTrending(); } catch (_) {}
      }
      if (data.isEmpty) {
        data = _defaultFeedVideos;
      }
      if (mounted) setState(() {
        _videos = data.cast<Map<String,dynamic>>();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _videos = _defaultFeedVideos;
        _loading = false;
      });
    }
  }

  static final List<Map<String, dynamic>> _defaultFeedVideos = [
    {
      'id': 'v1',
      'title': 'Mode Wax & Haute Couture 2026 👗',
      'description': 'Collection exclusive en Live Shopping ! Profitez du Co-Achat Groupé (-35%) et Séquestre Escrow QR.',
      'video_url': 'https://assets.mixkit.co/videos/preview/mixkit-fashion-model-showing-a-yellow-dress-41548-large.mp4',
      'thumbnail_url': 'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=800',
      'creator_id': 'c1',
      'creator_username': 'Sarah_Mode_Dakar',
      'creator_avatar_url': 'https://i.pravatar.cc/150?img=47',
      'likes_count': 14200,
      'comments_count': 890,
      'shares_count': 420,
      '_liked': false,
      'products': [
        {
          'id': 'p1',
          'name': 'Robe Haute Couture Wax',
          'price': 24900,
          'original_price': 38000,
          'image_url': 'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=400',
          'co_buying_discount': 35,
        }
      ]
    },
    {
      'id': 'v2',
      'title': 'Unboxing iPhone Pro Max 📱',
      'description': 'Smartphone 5G AMOLED dispo en Vente Flash & Tontine 4x sans frais avec garantie Séquestre QR.',
      'video_url': 'https://assets.mixkit.co/videos/preview/mixkit-hands-holding-a-smartphone-with-green-screen-41249-large.mp4',
      'thumbnail_url': 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?w=800',
      'creator_id': 'c2',
      'creator_username': 'Tech_Zone_Abidjan',
      'creator_avatar_url': 'https://i.pravatar.cc/150?img=12',
      'likes_count': 38900,
      'comments_count': 2410,
      'shares_count': 1150,
      '_liked': false,
      'products': [
        {
          'id': 'p2',
          'name': 'Smartphone Ultra AMOLED 5G',
          'price': 185000,
          'original_price': 240000,
          'image_url': 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?w=400',
          'co_buying_discount': 25,
        }
      ]
    },
    {
      'id': 'v3',
      'title': 'Sneakers Limited Edition 2026 👟',
      'description': 'Édition collector disponible en Enchères Live & Livraison Express Point Relais Quartier.',
      'video_url': 'https://assets.mixkit.co/videos/preview/mixkit-close-up-of-a-person-putting-on-sneakers-42686-large.mp4',
      'thumbnail_url': 'https://images.unsplash.com/photo-1552346154-21d32810aba3?w=800',
      'creator_id': 'c3',
      'creator_username': 'Kicks_Cotonou',
      'creator_avatar_url': 'https://i.pravatar.cc/150?img=33',
      'likes_count': 22400,
      'comments_count': 1300,
      'shares_count': 670,
      '_liked': false,
      'products': [
        {
          'id': 'p3',
          'name': 'Sneakers Air Legacy Edition',
          'price': 45000,
          'original_price': 60000,
          'image_url': 'https://images.unsplash.com/photo-1552346154-21d32810aba3?w=400',
          'co_buying_discount': 30,
        }
      ]
    },
  ];

  Future<void> _like(int i) async {
    final liked = _videos[i]['_liked'] as bool? ?? false;
    final count = int.tryParse(_videos[i]['likes_count']?.toString() ?? '0') ?? 0;
    if (mounted) setState(() {
      _videos[i]['_liked']      = !liked;
      _videos[i]['likes_count'] = count + (liked ? -1 : 1);
    });
    try {
      final api = ref.read(zovaApiProvider);
      liked ? await api.unlikeVideo(_videos[i]['id']) : await api.likeVideo(_videos[i]['id']);
    } catch (_) {
      if (mounted) setState(() {
        _videos[i]['_liked']      = liked;
        _videos[i]['likes_count'] = count;
      });
    }
  }

  void _comment(int i) => showModalBottomSheet(
    context: context, isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CommentsSheet(videoId: _videos[i]['id'] as String),
  );

  void _share(int i) => showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent,
    builder: (_) => _ShareSheet(video: _videos[i]),
  );

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)),
    );

    if (_videos.isEmpty) return Scaffold(
      backgroundColor: Colors.black,
      body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('🎬', style: TextStyle(fontSize: 64)),
        const SizedBox(height: 16),
        const Text('Aucune vidéo', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: () { setState(() => _loading = true); _load(); },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(14)),
            child: const Text('Actualiser', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ),
      ])),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      body: Stack(children: [
        PageView.builder(
          controller: _pageCtrl,
          scrollDirection: Axis.vertical,
          itemCount: _videos.length,
          onPageChanged: (i) => setState(() => _current = i),
          itemBuilder: (_, i) {
            final products = (_videos[i]['products'] as List? ?? [])
                .cast<Map<String,dynamic>>();
            return _VideoCard(
              key: ValueKey(_videos[i]['id']),
              video: _videos[i],
              isActive: i == _current,
              products: products,
              onLike: () => _like(i),
              onComment: () => _comment(i),
              onShare: () => _share(i),
            );
          },
        ),
        // Header
        SafeArea(child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(children: [
            ShaderMask(
              shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
              child: const Text('ZOVA', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Syne', letterSpacing: -1)),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => context.push('/flash-sales'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFF6B00), Color(0xFFFF0050)]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: const Color(0xFFFF0050).withOpacity(0.4), blurRadius: 8)],
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('⚡', style: TextStyle(fontSize: 12)),
                  SizedBox(width: 4),
                  Text('FLASH', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => context.push('/auctions'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black38, borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('🔨', style: TextStyle(fontSize: 12)),
                  SizedBox(width: 4),
                  Text('BID', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => context.push('/search'),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white12)),
                child: const Icon(Icons.search_rounded, color: Colors.white, size: 20)),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => context.push('/live'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: Colors.red.withOpacity(0.9), borderRadius: BorderRadius.circular(20)),
                child: const Row(children: [
                  Icon(Icons.circle, color: Colors.white, size: 8),
                  SizedBox(width: 5),
                  Text('LIVE', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1)),
                ]),
              ),
            ),
          ]),
        )),
      ]),
    );
  }
}

// ── VideoCard ─────────────────────────────────────────────────
class _VideoCard extends StatefulWidget {
  final Map<String,dynamic> video;
  final bool isActive;
  final List<Map<String,dynamic>> products;
  final VoidCallback onLike, onComment, onShare;

  const _VideoCard({
    super.key,
    required this.video,
    required this.isActive,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    this.products = const [],
  });

  @override State<_VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<_VideoCard> with SingleTickerProviderStateMixin {
  VideoPlayerController? _ctrl;
  bool _initialized = false;
  bool _showHeart   = false;
  bool _muted       = false;
  bool _showProduct = false;
  late AnimationController _heartAnim;

  @override
  void initState() {
    super.initState();
    _heartAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _initVideo();
  }

  @override
  void didUpdateWidget(_VideoCard old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !old.isActive && _initialized) _ctrl?.play();
    else if (!widget.isActive && old.isActive) _ctrl?.pause();
  }

  Future<void> _initVideo() async {
    final url = widget.video['video_url'] as String? ?? '';
    if (url.isEmpty) return;
    try {
      _ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
      await _ctrl!.initialize();
      _ctrl!.setLooping(true);
      _ctrl!.setVolume(_muted ? 0 : 1);
      if (widget.isActive) _ctrl!.play();
      if (mounted) setState(() => _initialized = true);
    } catch (_) {}
  }

  @override
  void dispose() { _heartAnim.dispose(); _ctrl?.dispose(); super.dispose(); }

  void _doubleTap() {
    widget.onLike();
    setState(() => _showHeart = true);
    _heartAnim.forward(from: 0).then((_) {
      if (mounted) setState(() => _showHeart = false);
    });
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    _ctrl?.setVolume(_muted ? 0 : 1);
  }

  String _fmt(int n) {
    if (n >= 1000000) return '${(n/1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n/1000).toStringAsFixed(1)}K';
    return '$n';
  }

  // ── Format prix avec devise internationale ────────────────
  String _formatPrice(dynamic price, String? currency) {
    final amount = double.tryParse(price?.toString() ?? '0') ?? 0;
    final curr = currency?.toUpperCase() ?? 'USD';
    switch (curr) {
      case 'XOF': return '${amount.toStringAsFixed(0)} FCFA';
      case 'EUR': return '€${amount.toStringAsFixed(2)}';
      case 'GBP': return '£${amount.toStringAsFixed(2)}';
      default:    return '\$${amount.toStringAsFixed(2)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final video    = widget.video;
    final liked    = video['_liked'] as bool? ?? false;
    final likes    = int.tryParse(video['likes_count']?.toString()    ?? '0') ?? 0;
    final comments = int.tryParse(video['comments_count']?.toString() ?? '0') ?? 0;
    final shares   = int.tryParse(video['shares_count']?.toString()   ?? '0') ?? 0;
    final creator  = video['creator_username'] as String? ?? 'creator';
    final creatorId= video['creator_id']       as String? ?? '';
    final verified = video['creator_verified'] as bool?   ?? false;
    final title    = video['title']            as String? ?? '';
    final desc     = video['description']      as String? ?? '';
    final tags     = (video['hashtags'] as List?)?.cast<String>() ?? [];
    final hasProducts = widget.products.isNotEmpty;

    return GestureDetector(
      onDoubleTap: _doubleTap,
      child: SizedBox.expand(child: Stack(fit: StackFit.expand, children: [

        // ── Vidéo ──
        _initialized && _ctrl != null
          ? FittedBox(fit: BoxFit.cover, child: SizedBox(
              width: _ctrl!.value.size.width, height: _ctrl!.value.size.height,
              child: VideoPlayer(_ctrl!)))
          : _VideoPlaceholder(video: video),

        // ── Gradient overlay ──
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          colors: [Color(0x88000000), Colors.transparent, Colors.transparent, Color(0xEE000000)],
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          stops: [0, 0.15, 0.5, 1],
        ))),

        // ── Double tap heart ──
        if (_showHeart) Center(child: ScaleTransition(
          scale: CurvedAnimation(parent: _heartAnim, curve: Curves.elasticOut),
          child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 120),
        )),

        // ── Progress bar ──
        if (_initialized && _ctrl != null) Positioned(
          bottom: 0, left: 0, right: 0,
          child: ValueListenableBuilder(
            valueListenable: _ctrl!,
            builder: (_, val, __) {
              final total = val.duration.inMilliseconds;
              final pos   = val.position.inMilliseconds;
              return LinearProgressIndicator(
                value: total > 0 ? pos / total : 0, minHeight: 2,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation(ZovaColors.primary),
              );
            },
          ),
        ),

        // ── Produit flottant (tag produit sur la vidéo) ──
        if (hasProducts && _showProduct)
          Positioned(
            bottom: 160, left: 16,
            child: GestureDetector(
              onTap: () => showAddToCartSheet(context, widget.products.first['product_id'] as String),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ZovaColors.primary.withOpacity(0.6), width: 1.5),
                  boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 16)],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  // Image produit
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: widget.products.first['image'] != null
                      ? Image.network(widget.products.first['image'] as String,
                          width: 48, height: 48, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _ProductEmoji())
                      : _ProductEmoji(),
                  ),
                  const SizedBox(width: 10),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      widget.products.first['title'] as String? ?? 'Produit',
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatPrice(
                        widget.products.first['base_price'],
                        widget.products.first['currency_code'] as String?,
                      ),
                      style: const TextStyle(color: ZovaColors.primary, fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ]),
                  const SizedBox(width: 10),
                  // Bouton ajouter
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: ZovaColors.gradientPrimary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('Acheter', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            ),
          ),

        // ── Info créateur + description ──
        Positioned(
          bottom: 70, left: 16, right: 80,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              GestureDetector(
                onTap: () => context.push('/user/$creatorId'),
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    gradient: ZovaColors.gradientPrimary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Center(child: Text(
                    creator.isNotEmpty ? creator[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18, fontFamily: 'Syne'),
                  )),
                ),
              ),
              const SizedBox(width: 10),
              Row(children: [
                Text('@$creator', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14,
                  shadows: [Shadow(color: Colors.black87, blurRadius: 6)])),
                if (verified) ...[const SizedBox(width: 4), const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 15)],
              ]),
              const SizedBox(width: 10),
              _FollowButton(creatorId: creatorId),
            ]),
            const SizedBox(height: 10),
            if (title.isNotEmpty) Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, height: 1.3,
                shadows: [Shadow(color: Colors.black87, blurRadius: 6)])),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(desc, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 13,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 4)])),
            ],
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: tags.take(4).map((t) =>
                Text('#$t', style: const TextStyle(color: ZovaColors.accent, fontSize: 13, fontWeight: FontWeight.w500,
                  shadows: [Shadow(color: Colors.black87, blurRadius: 4)]))).toList()),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.music_note_rounded, color: Colors.white70, size: 12),
                const SizedBox(width: 4),
                Text('Son original — @$creator', style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ]),
            ),
          ]),
        ),

        // ── Boutons d'action ──
        Positioned(
          right: 12, bottom: 80,
          child: Column(children: [
            _SideAction(
              child: Icon(liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: liked ? Colors.red : Colors.white, size: 28),
              label: _fmt(likes), onTap: widget.onLike, highlight: liked),
            _SideAction(
              child: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 26),
              label: _fmt(comments), onTap: widget.onComment),
            _SideAction(
              child: const Icon(Icons.reply_rounded, color: Colors.white, size: 26),
              label: _fmt(shares), onTap: widget.onShare),
            _SideAction(
              child: const Icon(Icons.bookmark_border_rounded, color: Colors.white, size: 26),
              label: 'Sauver', onTap: () {}),

            // ── Bouton Shop (réel, connecté à la BD) ──
            if (hasProducts)
              _SideAction(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    gradient: _showProduct ? ZovaColors.gradientPrimary : null,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 22))),
                ),
                label: 'Shop',
                highlight: _showProduct,
                onTap: () {
                  if (widget.products.length == 1) {
                    // 1 produit → ouvre directement le sheet
                    showAddToCartSheet(context, widget.products.first['product_id'] as String);
                  } else {
                    // Plusieurs produits → affiche le tag flottant
                    setState(() => _showProduct = !_showProduct);
                  }
                },
              ),

            _SideAction(
              child: Icon(_muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: Colors.white, size: 24),
              label: _muted ? 'Muet' : 'Son', onTap: _toggleMute),
          ]),
        ),
      ])),
    );
  }
}

class _ProductEmoji extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 48, height: 48, color: ZovaColors.bg3,
    child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 24))),
  );
}

// ── SideAction ────────────────────────────────────────────────
class _SideAction extends StatelessWidget {
  final Widget child; final String label; final VoidCallback onTap; final bool highlight;
  const _SideAction({required this.child, required this.label, required this.onTap, this.highlight = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Padding(padding: const EdgeInsets.only(bottom: 22),
      child: Column(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 50, height: 50,
          decoration: BoxDecoration(
            color: highlight ? ZovaColors.primary.withOpacity(0.2) : Colors.black38,
            shape: BoxShape.circle,
            border: Border.all(color: highlight ? ZovaColors.primary.withOpacity(0.4) : Colors.white12),
          ),
          child: Center(child: child),
        ),
        const SizedBox(height: 5),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600,
          shadows: [Shadow(color: Colors.black87, blurRadius: 4)])),
      ]),
    ),
  );
}

// ── VideoPlaceholder ──────────────────────────────────────────
class _VideoPlaceholder extends StatelessWidget {
  final Map<String,dynamic> video;
  const _VideoPlaceholder({required this.video});
  static final _grads = [
    [const Color(0xFF0d0221), const Color(0xFF1a0d3d)],
    [const Color(0xFF1a0521), const Color(0xFF0d1535)],
    [const Color(0xFF051a0d), const Color(0xFF0d2d1a)],
    [const Color(0xFF1a1205), const Color(0xFF2d1a05)],
  ];
  static const _emojis = ['🎬','✨','🔥','💎','🚀','🌟','🎵','🏆'];

  @override
  Widget build(BuildContext context) {
    final hash = (video['title'] as String? ?? '').hashCode.abs();
    final thumb = video['thumbnail_url'] as String?;
    return thumb != null && thumb.isNotEmpty
      ? Image.network(thumb, fit: BoxFit.cover, width: double.infinity, height: double.infinity,
          errorBuilder: (_, __, ___) => _placeholder(hash))
      : _placeholder(hash);
  }

  Widget _placeholder(int hash) => Container(
    decoration: BoxDecoration(gradient: LinearGradient(
      colors: _grads[hash % _grads.length],
      begin: Alignment.topLeft, end: Alignment.bottomRight,
    )),
    child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(_emojis[hash % _emojis.length], style: const TextStyle(fontSize: 72)),
      const SizedBox(height: 24),
      const CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2),
    ])),
  );
}

// ── CommentsSheet ─────────────────────────────────────────────
class _CommentsSheet extends ConsumerStatefulWidget {
  final String videoId;
  const _CommentsSheet({required this.videoId});
  @override ConsumerState<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<_CommentsSheet> {
  final _ctrl  = TextEditingController();
  final _focus = FocusNode();
  List<dynamic> _comments = [];
  bool _loading = true, _sending = false;

  @override void initState() { super.initState(); _load(); }
  @override void dispose()   { _ctrl.dispose(); _focus.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final data = await ref.read(zovaApiProvider).getComments(widget.videoId);
      if (mounted) setState(() { _comments = data; _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _send() async {
    if (_ctrl.text.trim().isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ref.read(zovaApiProvider).postComment(widget.videoId, _ctrl.text.trim());
      _ctrl.clear(); _focus.unfocus(); await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Impossible d\'envoyer le commentaire. Réessaie.'),
          backgroundColor: ZovaColors.error,
        ));
      }
    } finally { if (mounted) setState(() => _sending = false); }
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: ZovaColors.bg2, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    child: DraggableScrollableSheet(
      expand: false, initialChildSize: 0.65, maxChildSize: 0.92,
      builder: (_, ctrl) => Column(children: [
        Container(margin: const EdgeInsets.symmetric(vertical: 12), width: 40, height: 4,
          decoration: BoxDecoration(color: ZovaColors.bg4, borderRadius: BorderRadius.circular(2))),
        Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(children: [
            const Text('Commentaires', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
            const Spacer(),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: ZovaColors.bg3, borderRadius: BorderRadius.circular(12)),
              child: Text('${_comments.length}', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13))),
          ])),
        const Divider(color: ZovaColors.bg4, height: 1),
        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2))
          : _comments.isEmpty
            ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('💬', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 16),
                const Text('Aucun commentaire', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('Sois le premier !', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
              ]))
            : ListView.builder(
                controller: ctrl,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: _comments.length,
                itemBuilder: (_, i) {
                  final c    = _comments[i] as Map<String,dynamic>;
                  final name = c['username'] as String? ?? 'user';
                  return Padding(padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(width: 38, height: 38,
                        decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
                        child: Center(child: Text(name[0].toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('@$name', style: const TextStyle(color: ZovaColors.accent, fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Text(c['content'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4)),
                      ])),
                    ]));
                })),
        Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          decoration: const BoxDecoration(color: ZovaColors.bg2, border: Border(top: BorderSide(color: ZovaColors.bg4))),
          child: Row(children: [
            Expanded(child: TextField(
              controller: _ctrl, focusNode: _focus,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Ajoute un commentaire...', hintStyle: TextStyle(color: ZovaColors.text3Dark),
                filled: true, fillColor: ZovaColors.bg3,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onSubmitted: (_) => _send(),
            )),
            const SizedBox(width: 10),
            GestureDetector(onTap: _send, child: Container(
              width: 40, height: 40,
              decoration: const BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
              child: _sending
                ? const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
                : const Icon(Icons.send_rounded, color: Colors.white, size: 18),
            )),
          ]),
        ),
      ]),
    ),
  );
}

// ── ShareSheet ────────────────────────────────────────────────
class _ShareSheet extends StatelessWidget {
  final Map<String,dynamic> video;
  const _ShareSheet({required this.video});

  @override
  Widget build(BuildContext context) {
    final platforms = [
      {'emoji': '💬', 'label': 'WhatsApp',  'color': const Color(0xFF25D366)},
      {'emoji': '📘', 'label': 'Facebook',  'color': const Color(0xFF1877F2)},
      {'emoji': '🐦', 'label': 'Twitter',   'color': const Color(0xFF1DA1F2)},
      {'emoji': '📸', 'label': 'Instagram', 'color': const Color(0xFFE1306C)},
      {'emoji': '✈️', 'label': 'Telegram',  'color': const Color(0xFF0088CC)},
      {'emoji': '🔗', 'label': 'Copier',    'color': ZovaColors.primary},
    ];
    return Container(
      decoration: const BoxDecoration(color: ZovaColors.bg2, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: ZovaColors.bg4, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        const Text('Partager', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: platforms.map((p) => GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Column(children: [
              Container(width: 56, height: 56,
                decoration: BoxDecoration(color: (p['color'] as Color).withOpacity(0.15), shape: BoxShape.circle,
                  border: Border.all(color: (p['color'] as Color).withOpacity(0.3))),
                child: Center(child: Text(p['emoji'] as String, style: const TextStyle(fontSize: 24)))),
              const SizedBox(height: 6),
              Text(p['label'] as String, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11, fontWeight: FontWeight.w500)),
            ]),
          )).toList(),
        ),
      ]),
    );
  }
}

// ── FollowButton ──────────────────────────────────────────────
class _FollowButton extends ConsumerStatefulWidget {
  final String creatorId;
  const _FollowButton({required this.creatorId});
  @override ConsumerState<_FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends ConsumerState<_FollowButton> {
  bool _following = false;
  bool _loading   = false;

  @override
  void initState() { super.initState(); _checkFollow(); }

  Future<void> _checkFollow() async {
    try {
      final res = await ref.read(zovaApiProvider).isFollowing(widget.creatorId);
      if (mounted) setState(() => _following = res);
    } catch (_) {}
  }

  Future<void> _toggle() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      if (_following) await ref.read(zovaApiProvider).unfollow(widget.creatorId);
      else            await ref.read(zovaApiProvider).follow(widget.creatorId);
      if (mounted) setState(() => _following = !_following);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Action impossible. Réessaie.'),
          backgroundColor: ZovaColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_following) return const SizedBox.shrink();
    return GestureDetector(
      onTap: _toggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
        child: _loading
          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
          : const Text('+ Suivre', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    );
  }
}