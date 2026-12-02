import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/api/zova_api.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../widgets/add_to_cart_sheet.dart';

class _ProductQuery {
  final String? category;
  final String? search;
  final String sort;
  const _ProductQuery({this.category, this.search, this.sort = 'created_at_desc'});

  @override
  bool operator ==(Object other) =>
      other is _ProductQuery &&
      other.category == category &&
      other.search == search &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(category, search, sort);
}

final _productsQueryProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, _ProductQuery>((ref, q) async {
  final res = await ref.read(zovaApiProvider).getProductsList(
    category: (q.category != null && q.category!.isNotEmpty) ? q.category : null,
    search: (q.search != null && q.search!.isNotEmpty) ? q.search : null,
    sort: q.sort,
    limit: 30,
  );
  final raw = (res['products'] as List?) ?? (res['items'] as List?) ?? [];
  return raw.cast<Map<String, dynamic>>();
});

final _categoriesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final list = await ref.read(zovaApiProvider).getCategories();
  return list.cast<Map<String, dynamic>>();
});

final _flashSalesBannerProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final list = await ref.read(zovaApiProvider).getFlashSales();
  return list.cast<Map<String, dynamic>>();
});

final _exploreVideosProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>((ref, search) async {
  final api = ref.read(zovaApiProvider);
  final res = search.isEmpty ? await api.exploreVideos() : await api.exploreVideos(search: search);
  return res.cast<Map<String, dynamic>>();
});

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});
  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  String? _selectedCategory;
  String _sort = 'created_at_desc';
  bool _isDark = true;
  bool _showVideos = false;
  final Set<String> _favorites = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // Palette adaptative Clair / Sombre (inspirée du design boutique moderne)
  Color get _bg => _isDark ? const Color(0xFF0A0C14) : const Color(0xFFF6F7FB);
  Color get _cardBg => _isDark ? const Color(0xFF141824) : Colors.white;
  Color get _surfaceBg => _isDark ? const Color(0xFF1B2030) : const Color(0xFFEDEFF5);
  Color get _textPrimary => _isDark ? Colors.white : const Color(0xFF111827);
  Color get _textSecondary => _isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
  Color get _border => _isDark ? Colors.white.withOpacity(0.07) : const Color(0xFFE5E7EB);
  static const Color _ctaOrange = Color(0xFFFF5722);

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);
    final categoriesAsync = ref.watch(_categoriesProvider);
    final flashAsync = ref.watch(_flashSalesBannerProvider);

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: RefreshIndicator(
          color: _ctaOrange,
          onRefresh: () async {
            ref.invalidate(_productsQueryProvider);
            ref.invalidate(_categoriesProvider);
            ref.invalidate(_flashSalesBannerProvider);
            ref.invalidate(_exploreVideosProvider);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildTopHeader(user)),
              SliverToBoxAdapter(child: _buildSearchAndFilter()),
              SliverToBoxAdapter(child: _buildModeTabs()),
              if (!_showVideos) ...[
                SliverToBoxAdapter(child: _buildPromoOrLiveBanner(flashAsync)),
                SliverToBoxAdapter(child: _buildCategoriesRow(categoriesAsync)),
                _buildProductsSliver(),
              ] else
                _buildVideosSliver(),
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(AuthUser? user) {
    final username = user?.username ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: _surfaceBg,
            child: username.isNotEmpty
                ? Text(
                    username[0].toUpperCase(),
                    style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w800, fontSize: 16),
                  )
                : Icon(Icons.person_rounded, color: _textSecondary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username.isNotEmpty ? 'Bonjour,' : 'Bienvenue,',
                  style: TextStyle(color: _textSecondary, fontSize: 12),
                ),
                Text(
                  username.isNotEmpty ? '@$username' : 'Boutique ZOVA',
                  style: TextStyle(
                    color: _textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Panier rapide
          IconButton(
            onPressed: () => context.push('/cart'),
            tooltip: 'Panier',
            icon: Icon(Icons.shopping_cart_outlined, color: _textPrimary, size: 22),
          ),
          // Switch Clair / Sombre
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _isDark = !_isDark);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 58,
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: _isDark ? const Color(0xFF23293D) : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_isDark)
                    const Icon(Icons.wb_sunny_rounded, color: Colors.white54, size: 14)
                  else
                    Container(
                      width: 22,
                      height: 22,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.wb_sunny_rounded, color: Color(0xFFF59E0B), size: 14),
                    ),
                  if (_isDark)
                    Container(
                      width: 22,
                      height: 22,
                      decoration: const BoxDecoration(color: Color(0xFF0B0D14), shape: BoxShape.circle),
                      child: const Icon(Icons.nightlight_round, color: Color(0xFF38BDF8), size: 13),
                    )
                  else
                    const Icon(Icons.nightlight_round, color: Color(0xFF64748B), size: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: _cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _border),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  Icon(Icons.search_rounded, color: _textSecondary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      focusNode: _searchFocus,
                      onChanged: (v) => setState(() => _query = v.trim()),
                      cursorColor: _textPrimary,
                      style: TextStyle(color: _textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        filled: false,
                        hintText: _showVideos
                            ? 'Rechercher une vidéo...'
                            : 'Rechercher un produit...',
                        hintStyle: TextStyle(color: _textSecondary, fontSize: 13),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  if (_query.isNotEmpty)
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: _textSecondary, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _openSortSheet,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _border),
              ),
              child: Icon(Icons.tune_rounded, color: _textPrimary, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          _ModeChip(
            label: 'Boutique',
            icon: Icons.storefront_rounded,
            active: !_showVideos,
            isDark: _isDark,
            onTap: () => setState(() => _showVideos = false),
          ),
          const SizedBox(width: 8),
          _ModeChip(
            label: 'Vidéos',
            icon: Icons.play_circle_outline_rounded,
            active: _showVideos,
            isDark: _isDark,
            onTap: () => setState(() => _showVideos = true),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: () => context.push('/auctions'),
            icon: const Icon(Icons.gavel_rounded, size: 15, color: _ctaOrange),
            label: const Text('Enchères', style: TextStyle(color: _ctaOrange, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildPromoOrLiveBanner(AsyncValue<List<Map<String, dynamic>>> flashAsync) {
    return flashAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (sales) {
        if (sales.isEmpty) {
          // Raccourcis réels vers les hubs de la plateforme (sans fausse promo)
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Row(
              children: [
                Expanded(
                  child: _QuickHubTile(
                    icon: Icons.gavel_rounded,
                    title: 'Enchères Live',
                    subtitle: 'Temps réel',
                    color: _ctaOrange,
                    cardBg: _cardBg,
                    border: _border,
                    textPrimary: _textPrimary,
                    textSecondary: _textSecondary,
                    onTap: () => context.push('/auctions'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickHubTile(
                    icon: Icons.savings_rounded,
                    title: 'Tontines',
                    subtitle: 'Épargne 4x',
                    color: ZovaColors.primary,
                    cardBg: _cardBg,
                    border: _border,
                    textPrimary: _textPrimary,
                    textSecondary: _textSecondary,
                    onTap: () => context.push('/tontines'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickHubTile(
                    icon: Icons.favorite_rounded,
                    title: 'Dons',
                    subtitle: 'Impact réel',
                    color: ZovaColors.secondary,
                    cardBg: _cardBg,
                    border: _border,
                    textPrimary: _textPrimary,
                    textSecondary: _textSecondary,
                    onTap: () => context.push('/charities'),
                  ),
                ),
              ],
            ),
          );
        }

        final first = sales.first;
        final title = first['title']?.toString() ?? first['product_title']?.toString() ?? 'Vente Flash';
        final discount = first['discount_percent']?.toString();
        final img = first['image_url']?.toString() ?? first['product_image']?.toString();

        return GestureDetector(
          onTap: () => context.push('/flash-sales'),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _isDark
                    ? [const Color(0xFF1F2438), const Color(0xFF131724)]
                    : [const Color(0xFFEFF3FF), const Color(0xFFE5EAFA)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _border),
            ),
            child: Row(
              children: [
                if (discount != null && discount.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _ctaOrange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '-$discount%',
                      style: const TextStyle(color: _ctaOrange, fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                  ),
                if (discount != null && discount.isNotEmpty) const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('VENTE FLASH', style: TextStyle(color: _ctaOrange, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                      const SizedBox(height: 2),
                      Text(title, style: TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                if (img != null && img.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(img, width: 54, height: 54, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                  ),
                ] else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: _ctaOrange, borderRadius: BorderRadius.circular(20)),
                    child: const Text('Voir', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoriesRow(AsyncValue<List<Map<String, dynamic>>> catAsync) {
    return catAsync.when(
      loading: () => const SizedBox(height: 44),
      error: (_, __) => const SizedBox.shrink(),
      data: (cats) {
        if (cats.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Catégories', style: TextStyle(color: _textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                  if (_selectedCategory != null)
                    GestureDetector(
                      onTap: () => setState(() => _selectedCategory = null),
                      child: const Text('Tout voir', style: TextStyle(color: _ctaOrange, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: cats.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  if (i == 0) {
                    final active = _selectedCategory == null;
                    return _CategoryPill(
                      label: 'Tout',
                      active: active,
                      cardBg: _cardBg,
                      border: _border,
                      textPrimary: _textPrimary,
                      textSecondary: _textSecondary,
                      onTap: () => setState(() => _selectedCategory = null),
                    );
                  }
                  final c = cats[i - 1];
                  final id = (c['slug'] ?? c['id'] ?? '').toString();
                  final name = (c['name'] ?? c['title'] ?? 'Catégorie').toString();
                  final active = _selectedCategory == id;
                  return _CategoryPill(
                    label: name,
                    active: active,
                    cardBg: _cardBg,
                    border: _border,
                    textPrimary: _textPrimary,
                    textSecondary: _textSecondary,
                    onTap: () => setState(() => _selectedCategory = active ? null : id),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
          ],
        );
      },
    );
  }

  Widget _buildProductsSliver() {
    final q = _ProductQuery(category: _selectedCategory, search: _query, sort: _sort);
    final async = ref.watch(_productsQueryProvider(q));

    return async.when(
      loading: () => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisExtent: 256,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          delegate: SliverChildBuilderDelegate(
            (_, __) => Container(
              decoration: BoxDecoration(
                color: _cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _border),
              ),
            ),
            childCount: 6,
          ),
        ),
      ),
      error: (_, __) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(
              children: [
                Icon(Icons.cloud_off_rounded, color: _textSecondary, size: 40),
                const SizedBox(height: 10),
                Text('Impossible de charger les produits', style: TextStyle(color: _textSecondary, fontSize: 14)),
              ],
            ),
          ),
        ),
      ),
      data: (products) {
        if (products.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.storefront_outlined, color: _textSecondary, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      _query.isNotEmpty ? 'Aucun produit pour "$_query"' : 'Aucun produit disponible',
                      style: TextStyle(color: _textPrimary, fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Les produits publiés par les vendeurs apparaîtront ici.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisExtent: 262,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, i) => _buildProductCard(products[i]),
              childCount: products.length,
            ),
          ),
        );
      },
    );
  }

  Widget _buildProductCard(Map<String, dynamic> p) {
    final id = p['id']?.toString() ?? '';
    final title = (p['name'] ?? p['title'] ?? 'Produit').toString();
    final price = double.tryParse(p['base_price']?.toString() ?? p['price']?.toString() ?? '0') ?? 0;
    final cur = (p['currency_code'] ?? p['currency'] ?? 'XOF').toString();
    final rating = double.tryParse(p['average_rating']?.toString() ?? '0') ?? 0;
    final images = p['images'];
    String? img = p['primary_image']?.toString() ?? p['image_url']?.toString();
    if ((img == null || img.isEmpty) && images is List && images.isNotEmpty) {
      final first = images.first;
      img = first is Map ? first['url']?.toString() : first?.toString();
    }
    final isFav = _favorites.contains(id);

    return GestureDetector(
      onTap: id.isEmpty ? null : () => context.push('/product/$id'),
      child: Container(
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
          boxShadow: _isDark
              ? null
              : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image + Cœur favori
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
                    child: (img != null && img.isNotEmpty)
                        ? Image.network(
                            img,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _imagePlaceholder(),
                          )
                        : _imagePlaceholder(),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          if (isFav) {
                            _favorites.remove(id);
                          } else {
                            _favorites.add(id);
                          }
                        });
                      },
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.45),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: isFav ? const Color(0xFFFF3B5C) : Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Détails
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _textPrimary, fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 14),
                      const SizedBox(width: 3),
                      Text(
                        rating > 0 ? rating.toStringAsFixed(1) : 'Nouveau',
                        style: TextStyle(color: _textSecondary, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          CurrencyFormatter.format(price, currencyCode: cur),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ctaOrange,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: id.isEmpty ? null : () => showAddToCartSheet(context, id),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: _ctaOrange.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.add_shopping_cart_rounded, color: _ctaOrange, size: 17),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() => Container(
        color: _surfaceBg,
        child: Center(child: Icon(Icons.shopping_bag_outlined, color: _textSecondary, size: 34)),
      );

  Widget _buildVideosSliver() {
    final async = ref.watch(_exploreVideosProvider(_query));
    return async.when(
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator(color: _ctaOrange, strokeWidth: 2)),
        ),
      ),
      error: (_, __) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(child: Text('Erreur de chargement des vidéos', style: TextStyle(color: _textSecondary))),
        ),
      ),
      data: (videos) {
        if (videos.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Center(child: Text('Aucune vidéo trouvée', style: TextStyle(color: _textSecondary))),
            ),
          );
        }
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisExtent: 270,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, i) {
                final v = videos[i];
                final title = (v['title'] ?? '').toString();
                final thumb = v['thumbnail_url']?.toString();
                final creator = (v['creator_username'] ?? v['username'] ?? '').toString();
                return GestureDetector(
                  onTap: () => context.go('/feed'),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (thumb != null && thumb.isNotEmpty)
                          Image.network(thumb, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _imagePlaceholder())
                        else
                          _imagePlaceholder(),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.transparent, Color(0xCC000000)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 10,
                          left: 10,
                          right: 10,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                              if (creator.isNotEmpty)
                                Text('@$creator', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
              childCount: videos.length,
            ),
          ),
        );
      },
    );
  }

  void _openSortSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _cardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text('Trier les produits', style: TextStyle(color: _textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ...[
              ('created_at_desc', 'Plus récents'),
              ('popular', 'Populaires'),
              ('price_asc', 'Prix croissant'),
              ('price_desc', 'Prix décroissant'),
            ].map((item) => ListTile(
                  title: Text(item.$2, style: TextStyle(color: _textPrimary, fontSize: 14)),
                  trailing: _sort == item.$1 ? const Icon(Icons.check_rounded, color: _ctaOrange) : null,
                  onTap: () {
                    setState(() => _sort = item.$1);
                    Navigator.pop(ctx);
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final bool isDark;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFF5722) : (isDark ? const Color(0xFF141824) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? Colors.transparent : (isDark ? Colors.white12 : const Color(0xFFE5E7EB)),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: active ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF4B5563))),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : (isDark ? Colors.white70 : const Color(0xFF4B5563)),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String label;
  final bool active;
  final Color cardBg;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.label,
    required this.active,
    required this.cardBg,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFF5722).withOpacity(0.15) : cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? const Color(0xFFFF5722) : border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFFFF5722) : textSecondary,
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _QuickHubTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color cardBg;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback onTap;

  const _QuickHubTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.cardBg,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 6),
            Text(title, style: TextStyle(color: textPrimary, fontSize: 12, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(subtitle, style: TextStyle(color: textSecondary, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
