import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class VerificationRequestScreen extends ConsumerStatefulWidget {
  const VerificationRequestScreen({super.key});

  @override
  ConsumerState<VerificationRequestScreen> createState() => _VerificationRequestScreenState();
}

class _VerificationRequestScreenState extends ConsumerState<VerificationRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  
  String _selectedCategory = 'creator';
  String _selectedDocType = 'id_card';
  bool _isUploading = false;
  bool _isSubmitting = false;
  String? _uploadedDocUrl;
  bool _isSuccess = false;

  final Map<String, String> _categories = {
    'creator': 'Créateur de contenu / Influenceur 🌟',
    'business': 'Entreprise / Marque 🏢',
    'public_figure': 'Personnalité publique / Artiste 👑',
    'merchant': 'Vendeur / Commerçant 🛍️',
  };

  final Map<String, String> _docTypes = {
    'id_card': 'Carte Nationale d\'Identité (CNI)',
    'passport': 'Passeport International',
    'driver_license': 'Permis de Conduire',
  };

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadDoc() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
      if (picked == null || !mounted) return;

      setState(() => _isUploading = true);
      final api = ref.read(zovaApiProvider);
      final url = await api.uploadVerificationDocument(picked.path);

      if (mounted) {
        setState(() {
          _isUploading = false;
          _uploadedDocUrl = url;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle_rounded, color: Colors.greenAccent),
              SizedBox(width: 8),
              Text('Document officiel téléversé et chiffré !'),
            ]),
            backgroundColor: const Color(0xFF141424),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_uploadedDocUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Veuillez ajouter une pièce d\'identité'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref.read(zovaApiProvider).submitVerificationRequest(
        fullName: _nameCtrl.text.trim(),
        category: _selectedCategory,
        documentType: _selectedDocType,
        documentUrl: _uploadedDocUrl!,
        bio: _bioCtrl.text.trim(),
      );
      if (mounted) setState(() { _isSubmitting = false; _isSuccess = true; });
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06060E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Retour',
        ),
        title: const Text(
          'Demande de Badge Vérifié',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Syne'),
        ),
        centerTitle: true,
      ),
      body: _isSuccess ? _buildSuccessView() : _buildFormView(),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90, height: 90,
              decoration: BoxDecoration(
                gradient: ZovaColors.gradientPrimary,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.4), blurRadius: 24)],
              ),
              child: const Icon(Icons.verified_rounded, color: Colors.white, size: 48),
            ),
            const SizedBox(height: 24),
            const Text(
              'Demande transmise avec succès !',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Syne'),
            ),
            const SizedBox(height: 12),
            Text(
              'Notre équipe va examiner vos documents sous 24h à 48h. Vous recevrez une notification dès que votre badge bleu sera activé.',
              textAlign: TextAlign.center,
              style: TextStyle(color: ZovaColors.text3Dark, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 36),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity, height: 52,
                decoration: BoxDecoration(
                  gradient: ZovaColors.gradientPrimary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text('Retour au profil', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Intro banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [ZovaColors.primary.withOpacity(0.15), ZovaColors.secondary.withOpacity(0.1)],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ZovaColors.primary.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: ZovaColors.primary, size: 32),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Obtenez votre certification ZOVA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 4),
                        Text('Le badge certifié renforce la confiance de vos acheteurs, vos abonnés et la communauté.', style: TextStyle(color: ZovaColors.text3Dark, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Nom complet
            const Text('Nom complet / Nom officiel', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameCtrl,
              style: const TextStyle(color: Colors.white),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Veuillez saisir votre nom complet' : null,
              decoration: InputDecoration(
                hintText: 'ex: Jean Dupont',
                hintStyle: TextStyle(color: ZovaColors.text3Dark),
                filled: true,
                fillColor: const Color(0xFF0E0E18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF1E1E2E))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF1E1E2E))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: ZovaColors.primary)),
              ),
            ),

            const SizedBox(height: 20),

            // Catégorie
            const Text('Catégorie de compte', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF0E0E18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF1E1E2E)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCategory,
                  dropdownColor: const Color(0xFF0E0E18),
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
                  items: _categories.entries.map((e) => DropdownMenuItem(
                    value: e.key,
                    child: Text(e.value, style: const TextStyle(color: Colors.white, fontSize: 14)),
                  )).toList(),
                  onChanged: (val) => setState(() => _selectedCategory = val!),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Type de document
            const Text('Pièce d\'identité pour vérification', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF0E0E18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF1E1E2E)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedDocType,
                  dropdownColor: const Color(0xFF0E0E18),
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
                  items: _docTypes.entries.map((e) => DropdownMenuItem(
                    value: e.key,
                    child: Text(e.value, style: const TextStyle(color: Colors.white, fontSize: 14)),
                  )).toList(),
                  onChanged: (val) => setState(() => _selectedDocType = val!),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Televerser doc
            GestureDetector(
              onTap: _isUploading ? null : _pickAndUploadDoc,
              child: Container(
                height: 110,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF0E0E18),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _uploadedDocUrl != null ? Colors.greenAccent : ZovaColors.primary.withOpacity(0.4),
                    style: BorderStyle.solid,
                  ),
                ),
                child: Center(
                  child: _isUploading
                    ? const CircularProgressIndicator(color: ZovaColors.primary)
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _uploadedDocUrl != null ? Icons.task_alt_rounded : Icons.cloud_upload_rounded,
                            color: _uploadedDocUrl != null ? Colors.greenAccent : ZovaColors.primary,
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _uploadedDocUrl != null ? 'Document sélectionné (Prêt)' : 'Téléverser le recto du document',
                            style: TextStyle(
                              color: _uploadedDocUrl != null ? Colors.greenAccent : Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Bio ou preuve de réputation
            const Text('Présentation / Réseaux sociaux externes (optionnel)', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _bioCtrl,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Liens Instagram, TikTok, site web ou explication pour faciliter la vérification...',
                hintStyle: TextStyle(color: ZovaColors.text3Dark, fontSize: 13),
                filled: true,
                fillColor: const Color(0xFF0E0E18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF1E1E2E))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF1E1E2E))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: ZovaColors.primary)),
              ),
            ),

            const SizedBox(height: 32),

            // Bouton soumission
            GestureDetector(
              onTap: _isSubmitting ? null : _submit,
              child: Container(
                width: double.infinity, height: 54,
                decoration: BoxDecoration(
                  gradient: ZovaColors.gradientPrimary,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: ZovaColors.primary.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Center(
                  child: _isSubmitting
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send_rounded, color: Colors.white, size: 18),
                          SizedBox(width: 8),
                          Text('Envoyer la demande', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
