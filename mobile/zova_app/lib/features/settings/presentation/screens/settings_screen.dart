import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/api/zova_api.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  // Notifications
  bool _notifLikes      = true;
  bool _notifComments   = true;
  bool _notifFollowers  = true;
  bool _notifMessages   = true;
  bool _notifLive       = true;
  bool _notifSales      = true;

  // Confidentialité
  bool _privateAccount  = false;
  bool _showActivity    = true;
  bool _allowDuets      = true;
  bool _allowComments   = true;

  // Apparence
  bool _darkMode        = true;
  String _language      = 'Français';

  bool _saving = false;

  final _languages = ['Français', 'English', 'Español', 'Portugais', 'Arabe', 'Wolof'];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      body: SafeArea(child: Column(children: [

        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: const Color(0xFF0E0E18),
            border: Border(bottom: BorderSide(color: const Color(0xFF1e1e2e))),
          ),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(width: 40, height: 40,
                decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1e1e2e))),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18)),
            ),
            const SizedBox(width: 14),
            const Text('Paramètres', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, fontFamily: 'Syne')),
          ]),
        ),

        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // ── Compte ──
            _SectionTitle('👤 Compte'),
            _SettingsCard(children: [
              _ProfileTile(user: user),
              const Divider(color: const Color(0xFF1e1e2e), height: 1),
              _NavTile(Icons.person_outline_rounded,          'Modifier le profil',       () => _showEditProfile(context)),
              _NavTile(Icons.alternate_email_rounded,         'Changer le username',      () => _showChangeUsername(context)),
              _NavTile(Icons.email_outlined,                  'Changer l\'email',         () => _showChangeEmail(context)),
              _NavTile(Icons.phone_outlined,                  'Numéro de téléphone',      () {}),
            ]),

            const SizedBox(height: 20),

            // ── Sécurité ──
            _SectionTitle('🔒 Sécurité'),
            _SettingsCard(children: [
              _NavTile(Icons.lock_outline_rounded,            'Changer le mot de passe',  () => _showChangePassword(context)),
              _NavTile(Icons.security_outlined,               'Double authentification',   () => _showTwoFactor(context)),
              _NavTile(Icons.devices_outlined,                'Sessions actives',          () => _showSessions(context)),
              _NavTile(Icons.history_rounded,                 'Activité du compte',        () {}),
            ]),

            const SizedBox(height: 20),

            // ── Notifications ──
            _SectionTitle('🔔 Notifications'),
            _SettingsCard(children: [
              _SwitchTile('J\'aime',          Icons.favorite_rounded,       Colors.red,           _notifLikes,     (v) => setState(() => _notifLikes = v)),
              _SwitchTile('Commentaires',     Icons.comment_rounded,        ZovaColors.accent,    _notifComments,  (v) => setState(() => _notifComments = v)),
              _SwitchTile('Nouveaux abonnés', Icons.person_add_rounded,     ZovaColors.primary,   _notifFollowers, (v) => setState(() => _notifFollowers = v)),
              _SwitchTile('Messages',         Icons.message_rounded,        ZovaColors.secondary, _notifMessages,  (v) => setState(() => _notifMessages = v)),
              _SwitchTile('Lives',            Icons.live_tv_rounded,        Colors.red,           _notifLive,      (v) => setState(() => _notifLive = v)),
              _SwitchTile('Ventes',           Icons.shopping_bag_rounded,   ZovaColors.success,   _notifSales,     (v) => setState(() => _notifSales = v)),
            ]),

            const SizedBox(height: 20),

            // ── Confidentialité ──
            _SectionTitle('🛡️ Confidentialité'),
            _SettingsCard(children: [
              _SwitchTile('Compte privé',         Icons.lock_rounded,        ZovaColors.primary,   _privateAccount, (v) => setState(() => _privateAccount = v)),
              _SwitchTile('Afficher l\'activité', Icons.visibility_rounded,  ZovaColors.accent,    _showActivity,   (v) => setState(() => _showActivity = v)),
              _SwitchTile('Autoriser les duets',  Icons.content_copy_rounded,ZovaColors.secondary, _allowDuets,     (v) => setState(() => _allowDuets = v)),
              _SwitchTile('Autoriser commentaires',Icons.comment_outlined,   ZovaColors.gold,      _allowComments,  (v) => setState(() => _allowComments = v)),
              _NavTile(Icons.block_rounded,         'Comptes bloqués',         () {}),
              _NavTile(Icons.download_outlined,     'Télécharger mes données', () => _showDownloadData(context)),
            ]),

            const SizedBox(height: 20),

            // ── Apparence ──
            _SectionTitle('🎨 Apparence'),
            _SettingsCard(children: [
              _SwitchTile('Mode sombre', Icons.dark_mode_rounded, ZovaColors.primary, _darkMode, (v) => setState(() => _darkMode = v)),
              const Divider(color: const Color(0xFF1e1e2e), height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(children: [
                  const Icon(Icons.language_rounded, color: ZovaColors.text2Dark, size: 20),
                  const SizedBox(width: 14),
                  const Text('Langue', style: TextStyle(color: Colors.white, fontSize: 14)),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _showLanguagePicker(context),
                    child: Row(children: [
                      Text(_language, style: TextStyle(color: ZovaColors.primary, fontSize: 13, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_ios_rounded, color: ZovaColors.text3Dark, size: 12),
                    ]),
                  ),
                ]),
              ),
            ]),

            const SizedBox(height: 20),

            // ── Contenu ──
            _SectionTitle('📱 Contenu & Affichage'),
            _SettingsCard(children: [
              _NavTile(Icons.subtitles_outlined,    'Sous-titres automatiques', () {}),
              _NavTile(Icons.data_usage_rounded,    'Économie de données',      () {}),
              _NavTile(Icons.hd_rounded,            'Qualité vidéo',            () {}),
              _NavTile(Icons.volume_up_rounded,     'Autoplay avec son',        () {}),
            ]),

            const SizedBox(height: 20),

            // ── Support ──
            _SectionTitle('💬 Support'),
            _SettingsCard(children: [
              _NavTile(Icons.help_outline_rounded,  'Centre d\'aide',           () {}),
              _NavTile(Icons.bug_report_outlined,   'Signaler un problème',     () {}),
              _NavTile(Icons.star_outline_rounded,  'Évaluer l\'application',   () {}),
              _NavTile(Icons.info_outline_rounded,  'À propos de ZOVA',         () => _showAbout(context)),
            ]),

            const SizedBox(height: 20),

            // ── Légal ──
            _SectionTitle('📋 Légal'),
            _SettingsCard(children: [
              _NavTile(Icons.description_outlined,  'Conditions d\'utilisation', () {}),
              _NavTile(Icons.privacy_tip_outlined,  'Politique de confidentialité', () {}),
              _NavTile(Icons.cookie_outlined,       'Gestion des cookies',       () {}),
            ]),

            const SizedBox(height: 20),

            // Boutons actions
            GestureDetector(
              onTap: () => _showDeleteAccount(context),
              child: Container(
                width: double.infinity, padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ZovaColors.error.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ZovaColors.error.withOpacity(0.3)),
                ),
                child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.delete_forever_rounded, color: ZovaColors.error, size: 18),
                  SizedBox(width: 8),
                  Text('Supprimer mon compte', style: TextStyle(color: ZovaColors.error, fontSize: 14, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),

            const SizedBox(height: 12),

            GestureDetector(
              onTap: () async {
                await ref.read(authStateProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              child: Container(
                width: double.infinity, padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E0E18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF1e1e2e)),
                ),
                child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.logout_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Text('Se déconnecter', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),

            const SizedBox(height: 20),
            Center(child: Text('ZOVA v1.0.0 — Fait avec ❤️ en Afrique',
              style: TextStyle(color: ZovaColors.text3Dark, fontSize: 11))),
            const SizedBox(height: 30),
          ]),
        )),
      ])),
    );
  }

  // ── Sheets ────────────────────────────────────────────────────
  void _showEditProfile(BuildContext context) => showModalBottomSheet(
    context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
    builder: (_) => _EditProfileSheet(),
  );

  void _showChangeUsername(BuildContext context) => _showInputSheet(context, 'Changer le username', 'Nouveau username', Icons.alternate_email_rounded);
  void _showChangeEmail(BuildContext context)    => _showInputSheet(context, 'Changer l\'email',    'Nouvel email',     Icons.email_outlined);

  void _showInputSheet(BuildContext context, String title, String hint, IconData icon) {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          TextField(
            controller: ctrl, autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: hint, hintStyle: TextStyle(color: ZovaColors.text3Dark),
              prefixIcon: Icon(icon, color: ZovaColors.text2Dark, size: 20),
              filled: true, fillColor: const Color(0xFF131320),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary)),
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: double.infinity, height: 50,
              decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(14)),
              child: const Center(child: Text('Enregistrer', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)))),
          ),
        ]),
      ),
    );
  }

  void _showChangePassword(BuildContext context) {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          const Text('Changer le mot de passe', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          _PwdField(ctrl: oldCtrl,  hint: 'Mot de passe actuel'),
          const SizedBox(height: 10),
          _PwdField(ctrl: newCtrl,  hint: 'Nouveau mot de passe'),
          const SizedBox(height: 10),
          _PwdField(ctrl: confCtrl, hint: 'Confirmer le mot de passe'),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(width: double.infinity, height: 50,
              decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(14)),
              child: const Center(child: Text('Changer', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)))),
          ),
        ]),
      ),
    );
  }

  void _showTwoFactor(BuildContext context) => showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent,
    builder: (_) => Container(
      decoration: const BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        const Text('Double authentification', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF131320), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1e1e2e))),
          child: Column(children: [
            const Icon(Icons.security_rounded, color: ZovaColors.primary, size: 40),
            const SizedBox(height: 12),
            const Text('Sécurise ton compte', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('Active la 2FA pour protéger ton compte avec un code supplémentaire à chaque connexion.',
              style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13), textAlign: TextAlign.center),
          ]),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(width: double.infinity, height: 50,
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(14)),
            child: const Center(child: Text('Activer la 2FA', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)))),
        ),
      ]),
    ),
  );

  void _showSessions(BuildContext context) => showModalBottomSheet(
    context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
    builder: (_) => Container(
      decoration: const BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        const Text('Sessions actives', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        _SessionTile('Chrome — macOS', 'Session actuelle', Icons.computer_rounded, true),
        _SessionTile('Chrome — Android', 'Il y a 2 heures', Icons.phone_android_rounded, false),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(width: double.infinity, padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: ZovaColors.error.withOpacity(0.1), borderRadius: BorderRadius.circular(14), border: Border.all(color: ZovaColors.error.withOpacity(0.3))),
            child: const Center(child: Text('Déconnecter toutes les sessions', style: TextStyle(color: ZovaColors.error, fontSize: 14, fontWeight: FontWeight.w600)))),
        ),
      ]),
    ),
  );

  void _showLanguagePicker(BuildContext context) => showModalBottomSheet(
    context: context, backgroundColor: Colors.transparent,
    builder: (_) => Container(
      decoration: const BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        const Text('Choisir la langue', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        ..._languages.map((lang) => GestureDetector(
          onTap: () { setState(() => _language = lang); Navigator.pop(context); },
          child: Container(
            margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _language == lang ? ZovaColors.primary.withOpacity(0.1) : const Color(0xFF131320),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _language == lang ? ZovaColors.primary : const Color(0xFF1e1e2e)),
            ),
            child: Row(children: [
              Text(lang, style: TextStyle(color: _language == lang ? Colors.white : ZovaColors.text2Dark, fontSize: 14)),
              const Spacer(),
              if (_language == lang) const Icon(Icons.check_rounded, color: ZovaColors.primary, size: 18),
            ]),
          ),
        )).toList(),
      ]),
    ),
  );

  void _showDownloadData(BuildContext context) => showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFF0E0E18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Télécharger mes données', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      content: Text('Tu recevras un email avec toutes tes données dans 48h.', style: TextStyle(color: ZovaColors.text2Dark)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('Annuler', style: TextStyle(color: ZovaColors.text2Dark))),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(10)),
            child: const Text('Confirmer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
        ),
      ],
    ),
  );

  void _showDeleteAccount(BuildContext context) => showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFF0E0E18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Supprimer le compte', style: TextStyle(color: ZovaColors.error, fontWeight: FontWeight.w700)),
      content: Text('Cette action est irréversible. Toutes tes données seront supprimées définitivement.', style: TextStyle(color: ZovaColors.text2Dark)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('Annuler', style: TextStyle(color: ZovaColors.text2Dark))),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(color: ZovaColors.error, borderRadius: BorderRadius.circular(10)),
            child: const Text('Supprimer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
        ),
      ],
    ),
  );

  void _showAbout(BuildContext context) => showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFF0E0E18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 70, height: 70,
          decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
          child: const Center(child: Text('Z', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Syne')))),
        const SizedBox(height: 16),
        const Text('ZOVA', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, fontFamily: 'Syne')),
        const Text('Version 1.0.0', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 13)),
        const SizedBox(height: 8),
        Text('Social Commerce App — Fait avec ❤️ en Afrique 🌍', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12), textAlign: TextAlign.center),
      ]),
      actions: [
        Center(child: TextButton(onPressed: () => Navigator.pop(context), child: Text('Fermer', style: TextStyle(color: ZovaColors.primary)))),
      ],
    ),
  );
}

// ── Widgets helpers ───────────────────────────────────────────
class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
  );
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF1e1e2e))),
    child: Column(children: children),
  );
}

class _ProfileTile extends StatelessWidget {
  final AuthUser? user;
  const _ProfileTile({required this.user});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Row(children: [
      Container(width: 52, height: 52,
        decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, shape: BoxShape.circle),
        child: Center(child: Text(user?.username[0].toUpperCase() ?? 'U',
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Syne')))),
      const SizedBox(width: 14),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('@${user?.username ?? ''}', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        Text(user?.email ?? '', style: TextStyle(color: ZovaColors.text2Dark, fontSize: 12)),
      ]),
      const Spacer(),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(20)),
        child: Text(user?.role.toUpperCase() ?? 'USER', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
      ),
    ]),
  );
}

class _NavTile extends StatelessWidget {
  final IconData icon; final String label; final VoidCallback onTap;
  const _NavTile(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        Icon(icon, color: ZovaColors.text2Dark, size: 20),
        const SizedBox(width: 14),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
        const Spacer(),
        const Icon(Icons.arrow_forward_ios_rounded, color: ZovaColors.text3Dark, size: 13),
      ])),
  );
}

class _SwitchTile extends StatelessWidget {
  final String label; final IconData icon; final Color color;
  final bool value; final ValueChanged<bool> onChanged;
  const _SwitchTile(this.label, this.icon, this.color, this.value, this.onChanged);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(children: [
      Container(width: 34, height: 34,
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: color, size: 18)),
      const SizedBox(width: 14),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
      const Spacer(),
      Switch(
        value: value, onChanged: onChanged,
        activeColor: ZovaColors.primary,
        trackColor: MaterialStateProperty.resolveWith((s) =>
          s.contains(MaterialState.selected) ? ZovaColors.primary.withOpacity(0.3) : const Color(0xFF1e1e2e)),
      ),
    ]),
  );
}

class _SessionTile extends StatelessWidget {
  final String device, time; final IconData icon; final bool current;
  const _SessionTile(this.device, this.time, this.icon, this.current);
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: current ? ZovaColors.primary.withOpacity(0.1) : const Color(0xFF131320),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: current ? ZovaColors.primary.withOpacity(0.3) : const Color(0xFF1e1e2e)),
    ),
    child: Row(children: [
      Icon(icon, color: current ? ZovaColors.primary : ZovaColors.text2Dark, size: 22),
      const SizedBox(width: 12),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(device, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
        Text(time,   style: TextStyle(color: ZovaColors.text2Dark, fontSize: 11)),
      ]),
      const Spacer(),
      if (current) Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: ZovaColors.success.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
        child: const Text('Actuelle', style: TextStyle(color: ZovaColors.success, fontSize: 10, fontWeight: FontWeight.w600)),
      ) else GestureDetector(
        onTap: () {},
        child: const Text('Déconnecter', style: TextStyle(color: ZovaColors.error, fontSize: 12)),
      ),
    ]),
  );
}

class _PwdField extends StatefulWidget {
  final TextEditingController ctrl; final String hint;
  const _PwdField({required this.ctrl, required this.hint});
  @override State<_PwdField> createState() => _PwdFieldState();
}

class _PwdFieldState extends State<_PwdField> {
  bool _show = false;
  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.ctrl, obscureText: !_show,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      hintText: widget.hint, hintStyle: TextStyle(color: ZovaColors.text3Dark),
      prefixIcon: const Icon(Icons.lock_outline_rounded, color: ZovaColors.text2Dark, size: 20),
      suffixIcon: IconButton(
        icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: ZovaColors.text3Dark, size: 18),
        onPressed: () => setState(() => _show = !_show)),
      filled: true, fillColor: const Color(0xFF131320),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary)),
    ),
  );
}

class _EditProfileSheet extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(color: const Color(0xFF0E0E18), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFF1e1e2e), borderRadius: BorderRadius.circular(2))),
      const SizedBox(height: 20),
      const Text('Modifier le profil', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
      const SizedBox(height: 20),
      TextField(style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(hintText: 'Nom affiché', hintStyle: TextStyle(color: ZovaColors.text3Dark),
          filled: true, fillColor: const Color(0xFF131320),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary)))),
      const SizedBox(height: 10),
      TextField(maxLines: 3, style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(hintText: 'Bio', hintStyle: TextStyle(color: ZovaColors.text3Dark),
          filled: true, fillColor: const Color(0xFF131320),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: const Color(0xFF1e1e2e))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary)))),
      const SizedBox(height: 16),
      GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(width: double.infinity, height: 50,
          decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(14)),
          child: const Center(child: Text('Enregistrer', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)))),
      ),
    ]),
  );
}
