import '../widgets/moderation_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zova_app/features/commerce/presentation/widgets/add_to_cart_sheet.dart';
import '../widgets/watch_reward_toaster.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/services/video_optimizer_service.dart';


class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});
  @override ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _pageCtrl = PageController();
  List<Map<String,dynamic>> _videos = [];
  bool _loading = true;
  int  _current = 0;
  int  _page = 1;
  bool _loadingMore = false;
  bool _hasMore = true;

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

  bool _usingTrendingFallback = false;

  Future<void> _load() async {
    List<dynamic> data = [];
    try {
      data = await _fetchFeedFirstPage();
      if (data.isEmpty) {
        data = await _fetchTrendingFirstPage();
        _usingTrendingFallback = true;
      }
      if (data.isEmpty) _hasMore = false;
      if (mounted) setState(() {
        _videos = data.cast<Map<String,dynamic>>();
        _page = 1;
        _loading = false;
      });
    } catch (_) {
      // Vraie erreur réseau : on ne remplit jamais le feed avec du faux contenu.
      // L'écran affichera l'état "Aucune vidéo" avec un bouton Actualiser.
      if (mounted) setState(() {
        _videos = [];
        _hasMore = false;
        _loading = false;
      });
    }
  }

  Future<List<dynamic>> _fetchFeedFirstPage() async {
    final api = ref.read(zovaApiProvider);
    return await api.getFeed(page: 1);
  }

  Future<List<dynamic>> _fetchTrendingFirstPage() async {
    final api = ref.read(zovaApiProvider);
    return await api.getTrending(page: 1);
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    _loadingMore = true;
    try {
      final api = ref.read(zovaApiProvider);
      final nextPage = _page + 1;
      final data = _usingTrendingFallback
          ? await api.getTrending(page: nextPage)
          : await api.getFeed(page: nextPage);
      if (data.isEmpty) {
        _hasMore = false;
      } else if (mounted) {
        setState(() {
          _videos = [..._videos, ...data.cast<Map<String,dynamic>>()];
          _page = nextPage;
        });
      }
    } catch (_) {
      // Échec silencieux : on retentera au prochain déclenchement du scroll,
      // pas la peine d'interrompre l'expérience du feed pour un pic réseau ponctuel.
    } finally {
      _loadingMore = false;
    }
  }


  Future<void> _like(int i) async {
    HapticFeedback.lightImpact();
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
          onPageChanged: (i) {
            setState(() => _current = i);
            // À 3 vidéos de la fin, on charge la page suivante en arrière-plan
            if (i >= _videos.length - 3) _loadMore();
          },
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(children: [
            ShaderMask(
              shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
              child: const Text('ZOVA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Syne', letterSpacing: -1)),
            ),
            const Spacer(),
            // Copilote IA 24/7 direct button
            GestureDetector(
              onTap: () => context.push('/assistant'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF14192B),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF00F0C8).withOpacity(0.5)),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF00F0C8).withOpacity(0.2), blurRadius: 8),
                  ],
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.auto_awesome_rounded, color: Color(0xFF00F0C8), size: 13),
                  SizedBox(width: 4),
                  Text('IA COPILOT', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            // Flash Sales — dérivé de la marque (gold/primary), pas une couleur hors palette
            GestureDetector(
              onTap: () => context.push('/flash-sales'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [ZovaColors.gold, ZovaColors.secondary]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: ZovaColors.gold.withOpacity(0.35), blurRadius: 10)],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.bolt_rounded, color: Colors.white, size: 13),
                  const SizedBox(width: 3),
                  Text('FLASH', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            // Live — même famille de marque que Flash (gradient primaire), pouls animé
            // au lieu d'un rouge générique qui entre en compétition avec l'identité ZOVA.
            GestureDetector(
              onTap: () => context.push('/live'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  gradient: ZovaColors.gradientPrimary,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.35), blurRadius: 10)],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const _LivePulseDot(),
                  const SizedBox(width: 5),
                  Text('LIVE', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                ]),
              ),
            ),
          ]),
        )),
      ]),
    );
  }
}

// ── LivePulseDot ─────────────────────────────────────────────
// Point animé signalant "en direct" — remplace l'icône statique par un pouls
// discret, seule animation ambiante du header (restraint : un seul effet, pas plusieurs).
class _LivePulseDot extends StatefulWidget {
  const _LivePulseDot();
  @override
  State<_LivePulseDot> createState() => _LivePulseDotState();
}

class _LivePulseDotState extends State<_LivePulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut)),
    child: const Icon(Icons.circle, color: Colors.white, size: 7),
  );
}

// ── VideoCard ─────────────────────────────────────────────────
class _VideoCard extends ConsumerStatefulWidget {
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

  @override ConsumerState<_VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends ConsumerState<_VideoCard> with SingleTickerProviderStateMixin {
  VideoPlayerController? _ctrl;
  bool _initialized = false;
  bool _showHeart   = false;
  bool _muted       = false;
  bool _showProduct = false;
  bool _rewardRequested = false;
  bool _showRewardToaster = false;
  bool _isSpeedingUp = false;
  double _watchProgress = 0.0;
  int _coinsWon = 5;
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
    if (widget.isActive && !old.isActive && _initialized) {
      _ctrl?.play();
    } else if (!widget.isActive && old.isActive) {
      _ctrl?.pause();
      // Remet la vitesse à 1.0 si l'utilisateur changeait de page
      if (_isSpeedingUp) {
        _ctrl?.setPlaybackSpeed(1.0);
        _isSpeedingUp = false;
      }
    }
  }

  Future<void> _initVideo() async {
    final rawUrl = widget.video['video_url'] as String? ?? '';
    if (rawUrl.isEmpty) return;

    // Optimisation de bande passante & mode éco données ZOVA (-60% data)
    final optimizedUrl = VideoOptimizerService.instance.optimizeVideoUrl(rawUrl);

    try {
      _ctrl?.removeListener(_videoListener);
      _ctrl?.dispose();
      _ctrl = VideoPlayerController.networkUrl(Uri.parse(optimizedUrl));
      await _ctrl!.initialize();
      _ctrl!.setLooping(true);
      _ctrl!.setVolume(_muted ? 0 : 1);
      _ctrl!.addListener(_videoListener);
      if (widget.isActive) _ctrl!.play();
      if (mounted) setState(() => _initialized = true);

      // Suivi de l'estimation de bande passante économisée
      VideoOptimizerService.instance.trackDataSaved();
    } catch (_) {}
  }

  void _videoListener() {
    if (_ctrl == null || !widget.isActive) return;
    final total = _ctrl!.value.duration.inMilliseconds;
    final pos = _ctrl!.value.position.inMilliseconds;
    if (total > 0 && pos >= 0) {
      final currentProgress = (pos / total).clamp(0.0, 1.0);
      if ((currentProgress - _watchProgress).abs() > 0.02 && mounted) {
        setState(() => _watchProgress = currentProgress);
      }

      final pct = (pos / total * 100).toInt();
      if (pct >= 80 && !_rewardRequested) {
        _rewardRequested = true;
        _claimReward(pct);
      }
    }
  }

  Future<void> _claimReward(int pct) async {
    try {
      final res = await ref.read(zovaApiProvider).rewardWatch(widget.video['id'], pct);
      if (res['success'] == true && res['already_rewarded'] == false && mounted) {
        final coins = (res['coins_awarded'] as num?)?.toInt() ?? 5;
        HapticFeedback.heavyImpact();
        setState(() {
          _coinsWon = coins;
          _showRewardToaster = true;
        });
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted) setState(() => _showRewardToaster = false);
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _ctrl?.removeListener(_videoListener);
    _heartAnim.dispose();
    _ctrl?.dispose();
    super.dispose();
  }

  void _toggleDataSaver() async {
    final opt = VideoOptimizerService.instance;
    final nextMode = opt.isDataSaverActive ? VideoQualityMode.highDef : VideoQualityMode.dataSaver;
    await opt.setQualityMode(nextMode);
    HapticFeedback.mediumImpact();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(opt.isDataSaverActive
            ? '🌿 Mode Éco Données activé (Jusqu\'à 70% d\'économie)'
            : '💎 Mode Haute Définition activé'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: opt.isDataSaverActive ? const Color(0xFF10B981) : ZovaColors.primary,
      ));
      _initVideo();
    }
  }

  void _doubleTap() {
    HapticFeedback.mediumImpact();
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
      onLongPressStart: (_) {
        HapticFeedback.lightImpact();
        _ctrl?.setPlaybackSpeed(2.0);
        setState(() => _isSpeedingUp = true);
      },
      onLongPressEnd: (_) {
        _ctrl?.setPlaybackSpeed(1.0);
        setState(() => _isSpeedingUp = false);
      },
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

        // ── HUD Vitesse Rapide 2X (Pression Longue) ──
        if (_isSpeedingUp)
          Positioned(
            top: 60, left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: ZovaColors.accent, width: 1.5),
                  boxShadow: [
                    BoxShadow(color: ZovaColors.accent.withOpacity(0.4), blurRadius: 15),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt_rounded, color: ZovaColors.accent, size: 20),
                    SizedBox(width: 6),
                    Text(
                      '⚡ 2X VITESSE RAPIDE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // ── Data Saver Badge / Toggle Interactif ──
        Positioned(
          top: 16, left: 16,
          child: GestureDetector(
            onTap: _toggleDataSaver,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: VideoOptimizerService.instance.isDataSaverActive
                      ? ZovaColors.success
                      : Colors.white24,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    VideoOptimizerService.instance.isDataSaverActive
                        ? Icons.energy_savings_leaf_rounded
                        : Icons.hd_rounded,
                    color: VideoOptimizerService.instance.isDataSaverActive
                        ? ZovaColors.success
                        : Colors.white70,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    VideoOptimizerService.instance.isDataSaverActive
                        ? 'Éco -60% Data'
                        : 'HD 1080p',
                    style: TextStyle(
                      color: VideoOptimizerService.instance.isDataSaverActive
                          ? ZovaColors.success
                          : Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // ── Toast Récompense Coins TikTok-Style ──
        if (_showRewardToaster)
          Positioned(
            top: 70, left: 0, right: 0,
            child: Center(
              child: WatchRewardToaster(
                coinsEarned: _coinsWon,
                onDismiss: () => setState(() => _showRewardToaster = false),
              ),
            ),
          ),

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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                // Vitrine boutique : verre dépoli teinté marque plutôt qu'un noir plein —
                // signale "ceci est une fenêtre commerçante", pas un simple encart.
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [ZovaColors.bg2.withOpacity(0.92), ZovaColors.primaryDark.withOpacity(0.85)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.18), width: 1),
                  boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.35), blurRadius: 20, offset: const Offset(0, 6))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: widget.products.first['image'] != null
                      ? Image.network(widget.products.first['image'] as String,
                          width: 50, height: 50, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _ProductEmoji())
                      : _ProductEmoji(),
                  ),
                  const SizedBox(width: 11),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      widget.products.first['title'] as String? ?? 'Produit',
                      style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatPrice(
                        widget.products.first['base_price'],
                        widget.products.first['currency_code'] as String?,
                      ),
                      style: GoogleFonts.dmSans(color: ZovaColors.accent, fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ]),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: ZovaColors.gradientAccent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('Acheter', style: GoogleFonts.dmSans(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () {
                      context.push('/tontines');
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF4D8D).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFF4D8D), width: 1),
                      ),
                      child: const Text('Deal Groupé 👥', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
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
                Text('@$creator', style: GoogleFonts.dmSans(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14,
                  shadows: const [Shadow(color: Colors.black87, blurRadius: 6)])),
                if (verified) ...[const SizedBox(width: 4), const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 15)],
              ]),
              const SizedBox(width: 10),
              _FollowButton(creatorId: creatorId),
            ]),
            const SizedBox(height: 10),
            if (title.isNotEmpty) Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, height: 1.3,
                shadows: const [Shadow(color: Colors.black87, blurRadius: 6)])),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(desc, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(color: Colors.white70, fontSize: 13,
                  shadows: const [Shadow(color: Colors.black54, blurRadius: 4)])),
            ],
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: tags.take(4).map((t) =>
                Text('#$t', style: GoogleFonts.dmSans(color: ZovaColors.accent, fontSize: 13, fontWeight: FontWeight.w500,
                  shadows: const [Shadow(color: Colors.black87, blurRadius: 4)]))).toList()),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.music_note_rounded, color: Colors.white70, size: 12),
                const SizedBox(width: 4),
                Text('Son original — @$creator', style: GoogleFonts.dmSans(color: Colors.white70, fontSize: 11)),
              ]),
            ),
          ]),
        ),

        // ── Boutons d'action ──
        Positioned(
          right: 12, bottom: 80,
          child: Column(children: [
            // ── Compteur Circulaire de Récompense Pièces (Gamification Visuelle) ──
            _SideAction(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      value: (_watchProgress / 0.8).clamp(0.0, 1.0),
                      strokeWidth: 2.5,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation(
                        _rewardRequested ? ZovaColors.success : const Color(0xFFFFD700),
                      ),
                    ),
                  ),
                  Icon(
                    _rewardRequested ? Icons.check_circle_rounded : Icons.monetization_on_rounded,
                    color: _rewardRequested ? ZovaColors.success : const Color(0xFFFFD700),
                    size: 20,
                  ),
                ],
              ),
              label: _rewardRequested ? 'Reçu !' : '${(_watchProgress * 100).toInt()}%',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(_rewardRequested
                      ? 'Récompense de visionnage déjà obtenue pour cette vidéo !'
                      : 'Regarde au moins 80% de la vidéo pour débloquer tes ZOVA Coins !'),
                  duration: const Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                ));
              },
            ),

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

            ModerationButton(video: widget.video),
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
// Signature du feed : un anneau en gradient marque qui apparaît autour du bouton
// engagé (like/shop) au lieu du cercle plein générique — même geste que toutes
// les apps vidéo verticales, mais l'exécution porte la marque ZOVA, pas un clone.
class _SideAction extends StatelessWidget {
  final Widget child; final String label; final VoidCallback onTap; final bool highlight;
  const _SideAction({required this.child, required this.label, required this.onTap, this.highlight = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Padding(padding: const EdgeInsets.only(bottom: 22),
      child: Column(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          width: 50, height: 50,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            gradient: highlight ? ZovaColors.gradientPrimary : null,
            color: highlight ? null : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: highlight ? ZovaColors.bg1.withOpacity(0.4) : Colors.black38,
              shape: BoxShape.circle,
              border: highlight ? null : Border.all(color: Colors.white12),
            ),
            child: Center(child: child),
          ),
        ),
        const SizedBox(height: 5),
        Text(label, style: GoogleFonts.dmSans(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600,
          shadows: const [Shadow(color: Colors.black87, blurRadius: 4)])),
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
        const SizedBox(height: 20),
        GestureDetector(
          onTap: () {
            Navigator.pop(context);
            context.push('/promote', extra: {
              'videoId': video['id'],
              'thumbnail': video['thumbnail_url'],
              'title': video['title'] ?? '',
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF3B30), Color(0xFFFF8A00)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Booster avec ZOVA Promote 🚀', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
              ],
            ),
          ),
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
    if (widget.creatorId.trim().isEmpty) return;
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