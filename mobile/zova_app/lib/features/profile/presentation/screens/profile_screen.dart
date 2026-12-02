import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/i18n/app_localizations.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/api/zova_api.dart';


class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  Map<String,dynamic>? _profile;
  List<dynamic> _videos = [];
  bool _loading = true;
  bool _uploadingAvatar = false;
  int _coins = 0;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() { _tabCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final api  = ref.read(zovaApiProvider);
      final user = ref.read(authStateProvider);
      final results = await Future.wait([
        api.getMyProfile().catchError((_) => <String,dynamic>{}),
        api.getUserVideos(user?.username ?? '').catchError((_) => <dynamic>[]),
        api.getCoinBalance().catchError((_) => <String,dynamic>{}),
      ]);
      final profileData = results[0] as Map<String,dynamic>?;
      var videos = (results[1] as List?) ?? [];
      final coinsData = results[2] as Map<String,dynamic>?;
      final coins = int.tryParse(coinsData?['balance']?.toString() ?? '0') ?? 0;
      if (mounted) setState(() {
        _profile = (profileData?.isEmpty ?? true) ? _buildFallbackProfile(user) : profileData;
        _videos  = videos;
        _coins   = coins;
        _loading = false;
      });
    } catch (_) {
      final user = ref.read(authStateProvider);
      if (mounted) setState(() {
        _profile = _buildFallbackProfile(user);
        _videos  = [];
        _coins   = 0;
        _loading = false;
      });
    }
  }

  Map<String,dynamic>? _buildFallbackProfile(dynamic user) {
    return {
      'username'       : user?.username ?? 'utilisateur',
      'display_name'   : user?.username ?? 'Utilisateur ZOVA',
      'bio'            : 'Passionné(e) de Social Commerce & Live Shopping 🌍',
      'avatar_url'     : null,
      'followers_count': 0,
      'following_count': 0,
      'likes_count'    : 0,
      'is_verified'    : user?.isVerified ?? false,
      'is_creator'     : user?.isCreator ?? false,
      'created_at'     : DateTime.now().toIso8601String(),
    };
  }

  Future<void> _changeAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800, maxHeight: 800, imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingAvatar = true);
    try {
      final bytes = await picked.readAsBytes();
      final formData = FormData.fromMap({
        'avatar': MultipartFile.fromBytes(bytes,
          filename: 'avatar.jpg',
          contentType: DioMediaType('image', 'jpeg')),
      });

      final res = await ref.read(zovaApiProvider).dioClient.post(
        '/users/me/avatar',
        data: formData,
      );

      if (res.data['success'] == true) {
        final avatarUrl = res.data['data']['avatar_url'] as String;
        setState(() {
          _profile = Map<String,dynamic>.from(_profile ?? {});
          _profile!['avatar_url'] = avatarUrl;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
              SizedBox(width: 8), Text('Photo mise à jour !'),
            ]),
            backgroundColor: ZovaColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ));
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Row(children: [
            Icon(Icons.wifi_off_rounded, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Text('Connexion requise pour changer la photo', style: TextStyle(color: Colors.white)),
          ]),
          backgroundColor: ZovaColors.error,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  void _openEditProfile() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileSheet(
        profile: _profile ?? {},
        onSaved: (updated) {
          setState(() => _profile = {...?_profile, ...updated});
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);

    if (_loading) return const Scaffold(
      backgroundColor: ZovaColors.bg1,
      body: Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)),
    );

    final username    = _profile?['username']     as String? ?? user?.username ?? '';
    final displayName = (_profile?['displayName'] ?? _profile?['display_name']) as String? ?? username;
    final bio         = _profile?['bio']          as String? ?? '';
    final avatarUrl   = (_profile?['avatarUrl'] ?? _profile?['avatar_url']) as String?;
    final followers   = _profile?['followers_count'] as int? ?? 0;
    final following   = _profile?['following_count'] as int? ?? 0;
    final likes       = _profile?['likes_count']     as int? ?? 0;
    final isVerified  = _profile?['is_verified']     as bool? ?? false;
    final isCreator   = _profile?['is_creator']      as bool? ?? false;

    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: ZovaColors.bg1,
            automaticallyImplyLeading: false,
            actions: [
              GestureDetector(
                onTap: () => context.push('/wallet'),
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA500)]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFFFFD700).withOpacity(0.3), blurRadius: 6),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.monetization_on_rounded, color: Colors.black87, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '$_coins',
                        style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.language_rounded, color: Colors.white),
                tooltip: AppTranslations.text(context, 'language', 'Langue'),
                color: const Color(0xFF131320),
                onSelected: (code) => ref.read(localeProvider.notifier).state = Locale(code),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'fr', child: Text('🇫🇷 Français', style: TextStyle(color: Colors.white))),
                  PopupMenuItem(value: 'en', child: Text('🇬🇧 English', style: TextStyle(color: Colors.white))),
                  PopupMenuItem(value: 'es', child: Text('🇪🇸 Español', style: TextStyle(color: Colors.white))),
                  PopupMenuItem(value: 'ar', child: Text('🇸🇦 العربية', style: TextStyle(color: Colors.white))),
                  PopupMenuItem(value: 'fon', child: Text('🇧🇯 Fongbè', style: TextStyle(color: Colors.white))),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined, color: Colors.white),
                onPressed: () => context.push('/settings'),
                tooltip: AppTranslations.text(context, 'settings', 'Paramètres'),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(children: [
                // Cover photo
                Container(
                  height: 160,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [ZovaColors.primary.withOpacity(0.8), ZovaColors.secondary.withOpacity(0.6)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                  ),
                ),
                // Gradient overlay bas
                Positioned(bottom: 0, left: 0, right: 0, child: Container(
                  height: 100,
                  decoration: BoxDecoration(gradient: LinearGradient(
                    colors: [Colors.transparent, ZovaColors.bg1],
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  )),
                )),
                // Avatar
                Positioned(left: 20, bottom: 60, child: GestureDetector(
                  onTap: _changeAvatar,
                  child: Stack(children: [
                    Container(
                      width: 90, height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: ZovaColors.bg1, width: 3),
                        gradient: avatarUrl == null ? ZovaColors.gradientPrimary : null,
                      ),
                      child: ClipOval(child: avatarUrl != null
                        ? Image.network(avatarUrl, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _AvatarPlaceholder(name: displayName))
                        : _AvatarPlaceholder(name: displayName)),
                    ),
                    if (_uploadingAvatar)
                      Positioned.fill(child: Container(
                        decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                        child: const Center(child: SizedBox(width: 24, height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))),
                      )),
                    Positioned(bottom: 0, right: 0, child: Container(
                      width: 28, height: 28,
                      decoration: BoxDecoration(
                        gradient: ZovaColors.gradientPrimary,
                        shape: BoxShape.circle,
                        border: Border.all(color: ZovaColors.bg1, width: 2),
                      ),
                      child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 14),
                    )),
                  ]),
                )),
                // Nom + badges
                Positioned(left: 20, bottom: 60, child: Row(children: [
                  const SizedBox(width: 100),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text(displayName, style: const TextStyle(color: Colors.white,
                        fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
                      if (isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 18),
                      ],
                    ]),
                    Text('@$username', style: GoogleFonts.dmSans(color: ZovaColors.text2Dark, fontSize: 13)),
                  ]),
                ])),
              ]),
            ),
            bottom: TabBar(
              controller: _tabCtrl,
              labelColor: Colors.white,
              unselectedLabelColor: ZovaColors.text3Dark,
              indicatorColor: ZovaColors.primary,
              indicatorWeight: 2,
              tabs: [
                Tab(text: AppTranslations.text(context, 'videos', 'Vidéos')),
                Tab(text: AppTranslations.text(context, 'about', 'À propos')),
                Tab(text: AppTranslations.text(context, 'shop', 'Boutique')),
              ],
            ),
          ),
        ],
        body: Column(children: [
          // Stats + bouton edit
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(children: [
              _StatItem(label: AppTranslations.text(context, 'followers', 'Abonnés'), value: _formatCount(followers)),
              const SizedBox(width: 24),
              _StatItem(label: AppTranslations.text(context, 'following', 'Abonnements'), value: _formatCount(following)),
              const SizedBox(width: 24),
              _StatItem(label: AppTranslations.text(context, 'likes', 'Likes'), value: _formatCount(likes)),
              const Spacer(),
              GestureDetector(
                onTap: _openEditProfile,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: ZovaColors.bg3,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ZovaColors.bg4),
                  ),
                  child: Row(children: [
                    const Icon(Icons.edit_rounded, color: Colors.white, size: 14),
                    const SizedBox(width: 6),
                    Text(AppTranslations.text(context, 'edit', 'Modifier'), style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ]),
          ),

          const SizedBox(height: 12),

          // ── Services ZOVA ──
          _buildServicesBar(context),

          const SizedBox(height: 8),

          // Creator badge
          if (isCreator) Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: ZovaColors.gradientPrimary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.stars_rounded, color: Colors.white, size: 12),
                  const SizedBox(width: 4),
                  Text(AppTranslations.text(context, 'creator', 'Créateur'), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ]),
              ),
            ]),
          ),

          const SizedBox(height: 8),

          // Tabs content
          Expanded(child: TabBarView(controller: _tabCtrl, children: [
            // ── Tab Vidéos ──
            _videos.isEmpty
              ? _EmptyTab(icon: '🎬', label: AppTranslations.text(context, 'no_videos', 'Aucune vidéo'), sub: AppTranslations.text(context, 'publish_first', 'Publie ta première vidéo !'))
              : GridView.builder(
                  padding: const EdgeInsets.all(2),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, crossAxisSpacing: 2, mainAxisSpacing: 2, childAspectRatio: 0.7),
                  itemCount: _videos.length,
                  itemBuilder: (_, i) {
                    final v = _videos[i] as Map<String,dynamic>;
                    final thumb = v['thumbnail_url'] as String?;
                    final views = v['views_count'] as int? ?? 0;
                    return GestureDetector(
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: const Color(0xFF161626),
                          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                          builder: (ctx) => SafeArea(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 12),
                                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                                const SizedBox(height: 16),
                                ListTile(
                                  leading: const Icon(Icons.rocket_launch_rounded, color: Color(0xFFFF3B30)),
                                  title: const Text('Booster avec ZOVA Promote 🚀', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  subtitle: const Text('Multipliez vos vues réelles et vos commandes', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    context.push('/promote', extra: {
                                      'videoId': v['id'],
                                      'thumbnail': thumb,
                                      'title': v['title'] ?? '',
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      child: Stack(fit: StackFit.expand, children: [
                        thumb != null
                          ? Image.network(thumb, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(color: ZovaColors.bg3,
                                child: const Center(child: Text('🎬', style: TextStyle(fontSize: 32)))))
                          : Container(color: ZovaColors.bg3,
                              child: const Center(child: Text('🎬', style: TextStyle(fontSize: 32)))),
                        Positioned(
                          top: 6, right: 6,
                          child: GestureDetector(
                            onTap: () {
                              context.push('/promote', extra: {
                                'videoId': v['id'],
                                'thumbnail': thumb,
                                'title': v['title'] ?? '',
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFFF3B30), width: 1),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.rocket_launch_rounded, color: Color(0xFFFF3B30), size: 10),
                                  SizedBox(width: 3),
                                  Text('Boost', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned(bottom: 4, left: 4, child: Row(children: [
                          const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 14),
                          const SizedBox(width: 2),
                          Text(_formatCount(views),
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600,
                              shadows: [Shadow(color: Colors.black87, blurRadius: 4)])),
                        ])),
                      ]),
                    );
                  },
                ),

            // ── Tab À propos ──
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (bio.isNotEmpty) ...[
                  Text('Bio', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(bio, style: GoogleFonts.dmSans(color: ZovaColors.text2Dark, fontSize: 14, height: 1.6)),
                  const SizedBox(height: 20),
                ],
                Text('Informations', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                if (_profile?['website_url'] != null)
                  _InfoRow(icon: Icons.link_rounded, value: _profile!['website_url'] as String),
                if (_profile?['country_code'] != null)
                  _InfoRow(icon: Icons.location_on_outlined, value: _profile!['country_code'] as String),
                _InfoRow(icon: Icons.calendar_today_outlined,
                  value: 'Membre depuis ${_formatDate(_profile?['created_at'] as String?)}'),
                const SizedBox(height: 20),
                // Bouton modifier
                GestureDetector(
                  onTap: _openEditProfile,
                  child: Container(
                    width: double.infinity, height: 48,
                    decoration: BoxDecoration(
                      color: ZovaColors.bg3,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ZovaColors.bg4),
                    ),
                    child: const Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.edit_rounded, color: Colors.white, size: 16),
                      SizedBox(width: 8),
                      Text('Modifier mon profil', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                    ])),
                  ),
                ),
              ]),
            ),

            // ── Tab Boutique ──
            _EmptyTab(icon: '🛍️', label: 'Aucun produit', sub: 'Commence à vendre sur ZOVA !'),
          ])),
        ]),
      ),
    );
  }

  Widget _buildServicesBar(BuildContext context) {
    // Hubs de monétisation, gamification et sécurité ZOVA
    final services = [
      {'icon': Icons.account_balance_wallet_rounded, 'label': AppTranslations.text(context, 'wallet', 'Portefeuille'), 'route': '/wallet', 'color': ZovaColors.accent},
      {'icon': Icons.verified_rounded, 'label': AppTranslations.text(context, 'seller_gold', 'Vendeur Or'), 'route': '/seller-pro', 'color': const Color(0xFFFFD700)},
      {'icon': Icons.auto_awesome_rounded, 'label': AppTranslations.text(context, 'ai_copilot', 'Copilote IA'), 'route': '/assistant', 'color': const Color(0xFF00FFD1)},
      {'icon': Icons.stars_rounded, 'label': AppTranslations.text(context, 'gift_wheel', 'Roue Cadeaux'), 'route': '/rewards/wheel', 'color': ZovaColors.gold},
      {'icon': Icons.qr_code_scanner_rounded, 'label': AppTranslations.text(context, 'escrow_qr', 'Séquestre QR'), 'route': '/escrow/qr', 'color': ZovaColors.success},
      {'icon': Icons.card_giftcard_rounded, 'label': AppTranslations.text(context, 'ambassador', 'Ambassadeur'), 'route': '/ambassador', 'color': ZovaColors.primary},
      {'icon': Icons.bolt_rounded, 'label': AppTranslations.text(context, 'flash_sales', 'Flash Sales'), 'route': '/flash-sales', 'color': const Color(0xFFFF6B00)},
      {'icon': Icons.public_rounded, 'label': AppTranslations.text(context, 'impact', 'Impact'), 'route': '/impact', 'color': ZovaColors.secondary},
    ];

    return SizedBox(
      height: 64,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: services.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final s = services[i];
          final color = s['color'] as Color;
          return GestureDetector(
            onTap: () => context.push(s['route'] as String),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(s['icon'] as IconData, color: color, size: 18),
                const SizedBox(width: 8),
                Text(s['label'] as String, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
          );
        },
      ),
    );
  }

  String _formatCount(int n) {
    if (n >= 1000000) return '${(n/1000000).toStringAsFixed(1)}M';
    if (n >= 1000)    return '${(n/1000).toStringAsFixed(1)}K';
    return '$n';
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'N/A';
    final dt = DateTime.tryParse(dateStr);
    if (dt == null) return 'N/A';
    const months = ['jan', 'fév', 'mar', 'avr', 'mai', 'jun', 'jul', 'aoû', 'sep', 'oct', 'nov', 'déc'];
    return '${months[dt.month - 1]}. ${dt.year}';
  }
}

// ── Edit Profile Sheet ────────────────────────────────────────
class _EditProfileSheet extends ConsumerStatefulWidget {
  final Map<String,dynamic> profile;
  final void Function(Map<String,dynamic>) onSaved;
  const _EditProfileSheet({required this.profile, required this.onSaved});
  @override ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _bioCtrl;
  late TextEditingController _websiteCtrl;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl    = TextEditingController(text: widget.profile['display_name'] as String? ?? '');
    _bioCtrl     = TextEditingController(text: widget.profile['bio']          as String? ?? '');
    _websiteCtrl = TextEditingController(text: widget.profile['website_url']  as String? ?? '');
  }

  @override
  void dispose() { _nameCtrl.dispose(); _bioCtrl.dispose(); _websiteCtrl.dispose(); super.dispose(); }

  Future<void> _save() async {
    final name    = _nameCtrl.text.trim();
    final bio     = _bioCtrl.text.trim();
    final website = _websiteCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Le nom ne peut pas être vide');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      // On sauvegarde d'abord côté serveur — on ne met à jour l'affichage et on
      // n'annonce un succès que si la sauvegarde a réellement abouti, jamais avant.
      await ref.read(zovaApiProvider).updateProfile({
        'displayName': name, 'bio': bio,
        'websiteUrl' : website.isNotEmpty ? website : null,
      });
      widget.onSaved({'display_name': name, 'bio': bio, 'website_url': website});
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Text('Profil mis à jour !', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ]),
          backgroundColor: ZovaColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 3),
        ));
      }
    } catch (_) {
      // La sauvegarde a réellement échoué : on le dit clairement, on ne ferme pas
      // l'écran, et on ne prétend jamais que le profil a été mis à jour.
      if (mounted) setState(() => _error = 'Impossible de sauvegarder. Vérifie ta connexion et réessaie.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: ZovaColors.bg2,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(color: ZovaColors.bg4, borderRadius: BorderRadius.circular(2))),
        Row(children: [
          const Text('Modifier le profil', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
          const Spacer(),
          GestureDetector(onTap: () => Navigator.pop(context),
            child: Icon(Icons.close_rounded, color: ZovaColors.text3Dark)),
        ]),
        const SizedBox(height: 20),
        _EditField(controller: _nameCtrl, label: 'Nom affiché', hint: 'Ton nom', icon: Icons.person_outline_rounded, maxLength: 100),
        const SizedBox(height: 14),
        _EditField(controller: _bioCtrl, label: 'Bio', hint: 'Parle de toi...', icon: Icons.edit_note_rounded, maxLines: 3, maxLength: 500),
        const SizedBox(height: 14),
        _EditField(controller: _websiteCtrl, label: 'Site web', hint: 'https://...', icon: Icons.link_rounded, keyboard: TextInputType.url),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13)),
        ],
        const SizedBox(height: 20),
        GestureDetector(
          onTap: _saving ? null : _save,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200), height: 52, width: double.infinity,
            decoration: BoxDecoration(
              gradient: _saving ? null : ZovaColors.gradientPrimary,
              color: _saving ? ZovaColors.bg4 : null,
              borderRadius: BorderRadius.circular(14),
              boxShadow: _saving ? null : [BoxShadow(color: ZovaColors.primary.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Center(child: _saving
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Enregistrer', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700))),
          ),
        ),
      ])),
    );
  }
}

// ── Widgets helpers ───────────────────────────────────────────
class _AvatarPlaceholder extends StatelessWidget {
  final String name;
  const _AvatarPlaceholder({required this.name});
  @override
  Widget build(BuildContext context) => Container(
    color: ZovaColors.primary.withOpacity(0.2),
    child: Center(child: Text(
      name.isNotEmpty ? name[0].toUpperCase() : '?',
      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, fontFamily: 'Syne'),
    )),
  );
}

class _StatItem extends StatelessWidget {
  final String label, value;
  const _StatItem({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
    Text(label, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11)),
  ]);
}

class _InfoRow extends StatelessWidget {
  final IconData icon; final String value;
  const _InfoRow({required this.icon, required this.value});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(children: [
      Icon(icon, color: ZovaColors.text3Dark, size: 18),
      const SizedBox(width: 10),
      Text(value, style: TextStyle(color: ZovaColors.text2Dark, fontSize: 14)),
    ]),
  );
}

class _EmptyTab extends StatelessWidget {
  final String icon, label, sub;
  const _EmptyTab({required this.icon, required this.label, required this.sub});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(icon, style: const TextStyle(fontSize: 48)),
      const SizedBox(height: 12),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text(sub, style: TextStyle(color: ZovaColors.text3Dark, fontSize: 13)),
    ])),
  );
}

class _EditField extends StatelessWidget {
  final TextEditingController controller;
  final String label, hint;
  final IconData icon;
  final int maxLines, maxLength;
  final TextInputType? keyboard;

  const _EditField({
    required this.controller, required this.label,
    required this.hint, required this.icon,
    this.maxLines = 1, this.maxLength = 200, this.keyboard,
  });

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
    const SizedBox(height: 6),
    TextField(
      controller: controller, maxLines: maxLines, maxLength: maxLength,
      keyboardType: keyboard,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint, hintStyle: TextStyle(color: ZovaColors.text3Dark),
        prefixIcon: Icon(icon, color: ZovaColors.text3Dark, size: 18),
        filled: true, fillColor: ZovaColors.bg3,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ZovaColors.bg4)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: ZovaColors.bg4)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
        counterStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    ),
  ]);
}