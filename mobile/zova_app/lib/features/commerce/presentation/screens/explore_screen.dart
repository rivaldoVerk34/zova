import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

final _productsProvider = FutureProvider.autoDispose<List<Map<String,dynamic>>>((ref) async {
  final res = await ref.read(zovaApiProvider).searchProducts(query: '');
  return res.cast<Map<String,dynamic>>();
});

final _exploreProvider = FutureProvider.family.autoDispose<List<Map<String,dynamic>>, String>(
  (ref, tag) async {
    final api = ref.read(zovaApiProvider);
    final res = tag.isEmpty ? await api.exploreVideos() : await api.exploreVideos(hashtag: tag);
    return res.cast<Map<String,dynamic>>();
  },
);

final _searchProvider = FutureProvider.family.autoDispose<List<Map<String,dynamic>>, String>(
  (ref, q) async {
    final res = await ref.read(zovaApiProvider).exploreVideos(search: q);
    return res.cast<Map<String,dynamic>>();
  },
);

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});
  @override ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> with SingleTickerProviderStateMixin {
  final _searchCtrl  = TextEditingController();
  final _searchFocus = FocusNode();
  String  _query     = '';
  String  _activeTag = '';
  bool    _searching = false;
  bool    _showProducts = false;

  late AnimationController _animCtrl;

  final _cats = [
    {'label': 'Tout',      'icon': '🔥', 'tag': ''},
    {'label': 'Fashion',   'icon': '👗', 'tag': 'fashion'},
    {'label': 'Tech',      'icon': '📱', 'tag': 'tech'},
    {'label': 'Food',      'icon': '🍕', 'tag': 'food'},
    {'label': 'Sport',     'icon': '⚽', 'tag': 'sport'},
    {'label': 'Music',     'icon': '🎵', 'tag': 'music'},
    {'label': 'Art',       'icon': '🎨', 'tag': 'art'},
    {'label': 'Travel',    'icon': '✈️', 'tag': 'travel'},
    {'label': 'Comedy',    'icon': '😂', 'tag': 'comedy'},
    {'label': 'Lifestyle', 'icon': '🌟', 'tag': 'lifestyle'},
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500))..forward();
    _searchFocus.addListener(() => setState(() => _searching = _searchFocus.hasFocus));
  }

  @override
  void dispose() { _animCtrl.dispose(); _searchCtrl.dispose(); _searchFocus.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(child: Column(children: [
        _buildHeader(),
        _buildQuickFeatures(),
        const SizedBox(height: 10),
        _buildCategories(),
        const SizedBox(height: 12),
        Expanded(child: _query.isNotEmpty ? _buildSearch() : _buildGrid()),
      ])),
    );
  }

  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: Column(children: [
      Row(children: [
        ShaderMask(
          shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
          child: const Text('Explorer', style: TextStyle(color: Colors.white, fontSize: 26,
            fontWeight: FontWeight.w800, fontFamily: 'Syne', letterSpacing: -1)),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [ZovaColors.secondary.withOpacity(0.15), ZovaColors.primary.withOpacity(0.15)]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ZovaColors.secondary.withOpacity(0.35)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.trending_up_rounded, color: ZovaColors.secondary, size: 13),
            const SizedBox(width: 5),
            Text('Tendances', style: GoogleFonts.dmSans(color: ZovaColors.secondary, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
        ),
      ]),
      const SizedBox(height: 12),
      // Search bar
      AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 48,
        decoration: BoxDecoration(
          color: _searching ? const Color(0xFF18182A) : const Color(0xFF131320),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _searching ? ZovaColors.primary : ZovaColors.bg4.withOpacity(0.5),
            width: _searching ? 1.5 : 1),
          boxShadow: _searching ? [BoxShadow(color: ZovaColors.primary.withOpacity(0.15), blurRadius: 16)] : [],
        ),
        child: Row(children: [
          const SizedBox(width: 14),
          Icon(Icons.search_rounded, color: _searching ? ZovaColors.primary : ZovaColors.text3Dark, size: 20),
          const SizedBox(width: 10),
          Expanded(child: TextField(
            controller: _searchCtrl, focusNode: _searchFocus,
            onChanged: (v) => setState(() { _query = v; if (v.isNotEmpty) _activeTag = ''; }),
            style: GoogleFonts.dmSans(color: Colors.white, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'Rechercher vidéos, créateurs...',
              hintStyle: GoogleFonts.dmSans(color: ZovaColors.text3Dark, fontSize: 14),
              border: InputBorder.none, contentPadding: EdgeInsets.zero,
            ),
          )),
          if (_query.isNotEmpty) GestureDetector(
            onTap: () { _searchCtrl.clear(); setState(() => _query = ''); _searchFocus.unfocus(); },
            child: Padding(padding: const EdgeInsets.all(12),
              child: Icon(Icons.close_rounded, color: ZovaColors.text3Dark, size: 18)),
          ),
        ]),
      ),
    ]),
  );

  Widget _buildQuickFeatures() {
    // Chaque feature reprend une couleur de la palette ZOVA (secondary/accent/primary)
    // plutôt que des teintes Material génériques — cohérent avec le reste de l'app.
    final features = [
      {'icon': Icons.favorite_rounded, 'label': 'Dons', 'route': '/charities', 'color': ZovaColors.secondary},
      {'icon': Icons.groups_rounded, 'label': 'Ambassadeur', 'route': '/ambassador', 'color': ZovaColors.accent},
      {'icon': Icons.savings_rounded, 'label': 'Tontine', 'route': '/tontines', 'color': ZovaColors.primary},
    ];

    return SizedBox(
      height: 72,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: features.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, i) {
          final f = features[i];
          final color = f['color'] as Color;
          return GestureDetector(
            onTap: () => context.push(f['route'] as String),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: color.withOpacity(0.35)),
                  ),
                  child: Icon(f['icon'] as IconData, color: color, size: 22),
                ),
                const SizedBox(height: 4),
                Text(
                  f['label'] as String,
                  style: GoogleFonts.dmSans(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategories() => SizedBox(
    height: 38,
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      scrollDirection: Axis.horizontal,
      itemCount: _cats.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final cat    = _cats[i];
        final tag    = cat['tag'] as String;
        final active = _activeTag == tag && _query.isEmpty;
        return GestureDetector(
          onTap: () { setState(() { _activeTag = tag; _query = ''; _searchCtrl.clear(); }); _searchFocus.unfocus(); },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              gradient: active ? ZovaColors.gradientPrimary : null,
              color: active ? null : const Color(0xFF131320),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: active ? Colors.transparent : ZovaColors.bg4.withOpacity(0.5)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(cat['icon'] as String, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(cat['label'] as String, style: GoogleFonts.dmSans(
                color: active ? Colors.white : ZovaColors.text2Dark,
                fontSize: 13, fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
            ]),
          ),
        );
      },
    ),
  );

  Widget _buildToggle() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Container(
      height: 40,
      decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
      child: Row(children: [
        Expanded(child: GestureDetector(
          onTap: () => setState(() => _showProducts = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              gradient: !_showProducts ? ZovaColors.gradientPrimary : null,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.play_circle_outline_rounded, size: 15, color: Colors.white),
              const SizedBox(width: 5),
              Text('Vidéos', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: !_showProducts ? FontWeight.w700 : FontWeight.w400)),
            ])),
          ),
        )),
        Expanded(child: GestureDetector(
          onTap: () => setState(() => _showProducts = true),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              gradient: _showProducts ? ZovaColors.gradientPrimary : null,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.shopping_bag_outlined, size: 15, color: Colors.white),
              const SizedBox(width: 5),
              Text('Produits', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: _showProducts ? FontWeight.w700 : FontWeight.w400)),
            ])),
          ),
        )),
      ]),
    ),
  );

  Widget _buildProducts() {
    final async = ref.watch(_productsProvider);
    return async.when(
      loading: () => _shimmer(),
      error: (_, __) => _empty('Erreur de chargement', '😕'),
      data: (products) => products.isEmpty ? _empty('Aucun produit', '🛍️') : RefreshIndicator(
        color: ZovaColors.primary, backgroundColor: const Color(0xFF0E0E18),
        onRefresh: () async => ref.refresh(_productsProvider),
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
          physics: const BouncingScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.75),
          itemCount: products.length,
          itemBuilder: (_, i) {
            final p = products[i];
            final title = p['title'] as String? ?? '';
            final price = double.tryParse(p['base_price']?.toString() ?? '0') ?? 0;
            final images = p['images'];
            String? img;
            if (images is List && images.isNotEmpty) img = images[0] as String?;
            else if (images is String) img = images;
            return GestureDetector(
              onTap: () {},
              child: Container(
                decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 3, child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    child: img != null && img.isNotEmpty
                      ? Image.network(img, fit: BoxFit.cover, width: double.infinity, errorBuilder: (_, __, ___) => _prodFallback())
                      : _prodFallback(),
                  )),
                  Expanded(flex: 2, child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(title, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600, height: 1.3), maxLines: 2, overflow: TextOverflow.ellipsis),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        ShaderMask(
                          shaderCallback: (b) => ZovaColors.gradientPrimary.createShader(b),
                          child: Text('\$${price.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(8)),
                          child: const Text('Acheter', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                        ),
                      ]),
                    ]),
                  )),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _prodFallback() => Container(color: const Color(0xFF131320), child: const Center(child: Text('🛍️', style: TextStyle(fontSize: 36))));

  Widget _buildSearch() {
    final async = ref.watch(_searchProvider(_query));
    return async.when(
      loading: () => _shimmer(),
      error:   (_, __) => _empty('Erreur de chargement', '😕'),
      data:    (v) => v.isEmpty ? _empty('Aucun résultat pour "$_query"', '🔍') : _staggeredGrid(v),
    );
  }

  Widget _buildGrid() {
    final async = ref.watch(_exploreProvider(_activeTag));
    return async.when(
      loading: () => _shimmer(),
      error:   (_, __) => _empty('Erreur de chargement', '😕'),
      data:    (v) => v.isEmpty ? _empty('Aucune vidéo', '🎬') : _staggeredGrid(v),
    );
  }

  Widget _staggeredGrid(List<Map<String,dynamic>> videos) {
    return RefreshIndicator(
      color: ZovaColors.primary, backgroundColor: ZovaColors.bg2,
      onRefresh: () async {
        ref.refresh(_exploreProvider(_activeTag));
        ref.refresh(_searchProvider(_query));
      },
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8,
          childAspectRatio: 0.68,
        ),
        itemCount: videos.length,
        itemBuilder: (_, i) => _AnimatedCard(
          video: videos[i],
          delay: Duration(milliseconds: (i % 6) * 60),
        ),
      ),
    );
  }

  Widget _shimmer() => GridView.builder(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.68),
    itemCount: 8,
    itemBuilder: (_, i) => _ShimmerCard(delay: Duration(milliseconds: i * 80)),
  );

  Widget _empty(String msg, String emoji) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Text(emoji, style: const TextStyle(fontSize: 56)),
    const SizedBox(height: 16),
    Text(msg, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
    const SizedBox(height: 8),
    Text('Sois le premier à publier !', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
  ]));
}

// ── Carte animée ──────────────────────────────────────────────
class _AnimatedCard extends StatefulWidget {
  final Map<String,dynamic> video;
  final Duration delay;
  const _AnimatedCard({required this.video, required this.delay});
  @override State<_AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<_AnimatedCard> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade, _scale;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fade  = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    Future.delayed(widget.delay, () { if (mounted) _ctrl.forward(); });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    child: ScaleTransition(scale: _scale, child: _VideoCard(video: widget.video)),
  );
}

// ── VideoCard ─────────────────────────────────────────────────
class _VideoCard extends StatelessWidget {
  final Map<String,dynamic> video;
  const _VideoCard({required this.video});

  String _fmt(int n) => n >= 1000000 ? '${(n/1000000).toStringAsFixed(1)}M' : n >= 1000 ? '${(n/1000).toStringAsFixed(1)}K' : '$n';
  String _dur(int ms) { final s = ms ~/ 1000; return '${s ~/ 60}:${(s % 60).toString().padLeft(2,'0')}'; }

  @override
  Widget build(BuildContext context) {
    final thumb    = video['thumbnail_url'] as String?;
    final title    = video['title'] as String? ?? '';
    final creator  = video['creator_username'] as String? ?? '';
    final views    = int.tryParse(video['views_count']?.toString() ?? '0') ?? 0;
    final likes    = int.tryParse(video['likes_count']?.toString()  ?? '0') ?? 0;
    final duration = int.tryParse(video['duration_ms']?.toString()  ?? '0') ?? 0;
    final verified = video['creator_verified'] as bool? ?? false;

    return GestureDetector(
      onTap: () {},
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF131320),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(fit: StackFit.expand, children: [
            // Thumbnail
            thumb != null && thumb.isNotEmpty
              ? Image.network(thumb, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _fallback(title),
                  loadingBuilder: (_, child, loading) => loading == null ? child : _fallback(title))
              : _fallback(title),

            // Gradient overlay
            const DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, Colors.transparent, Color(0xDD000000)],
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                stops: [0, 0.5, 1],
              ),
            )),

            // Durée
            Positioned(top: 10, right: 10, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7), borderRadius: BorderRadius.circular(8)),
              child: Text(_dur(duration), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
            )),

            // Bouton play
            Positioned(top: 10, left: 10, child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15), shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.3))),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 18),
            )),

            // Info bas
            Positioned(bottom: 0, left: 0, right: 0,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title, style: GoogleFonts.dmSans(color: Colors.white, fontSize: 12,
                    fontWeight: FontWeight.w700, height: 1.3,
                    shadows: const [Shadow(color: Colors.black, blurRadius: 4)]),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Row(children: [
                    Container(width: 20, height: 20,
                      decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
                      child: Center(child: Text(
                        creator.isNotEmpty ? creator[0].toUpperCase() : '?',
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)))),
                    const SizedBox(width: 5),
                    Expanded(child: Row(children: [
                      Flexible(child: Text('@$creator',
                        style: GoogleFonts.dmSans(color: ZovaColors.text2Dark, fontSize: 10),
                        overflow: TextOverflow.ellipsis)),
                      if (verified) ...[
                        const SizedBox(width: 3),
                        const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 10),
                      ],
                    ])),
                    Row(children: [
                      const Icon(Icons.favorite_rounded, color: Colors.red, size: 11),
                      const SizedBox(width: 3),
                      Text(_fmt(likes), style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      const Icon(Icons.play_arrow_rounded, color: Colors.white54, size: 12),
                      const SizedBox(width: 2),
                      Text(_fmt(views), style: const TextStyle(color: Colors.white54, fontSize: 10)),
                    ]),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _fallback(String title) {
    final grads = [
      [const Color(0xFF1a0533), const Color(0xFF0d1a2e)],
      [const Color(0xFF0d2a1a), const Color(0xFF1a1a0d)],
      [const Color(0xFF2a0d1a), const Color(0xFF1a0533)],
      [const Color(0xFF051a2a), const Color(0xFF0d2a1a)],
    ];
    final emojis = ['🎬','✨','🔥','💎','🚀','🌟','🎵','🏆'];
    final hash = title.hashCode.abs();
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(
        colors: grads[hash % grads.length], begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: Center(child: Text(emojis[hash % emojis.length], style: const TextStyle(fontSize: 40))),
    );
  }
}

// ── Shimmer Card ──────────────────────────────────────────────
class _ShimmerCard extends StatefulWidget {
  final Duration delay;
  const _ShimmerCard({required this.delay});
  @override State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    Future.delayed(widget.delay, () { if (mounted) _ctrl.forward(); });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    builder: (_, __) => ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [const Color(0xFF131320), Color.lerp(const Color(0xFF131320), const Color(0xFF1e1e35), _anim.value)!, const Color(0xFF131320)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
  );
}
