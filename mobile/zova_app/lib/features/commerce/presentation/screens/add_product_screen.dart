import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/api/zova_api.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  const AddProductScreen({super.key});
  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = ValueKey('add_product_form');
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  List<dynamic> _categories = [];
  String? _selectedCategoryId;
  bool _loadingCategories = true;

  final List<XFile> _images = [];
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final api = ref.read(zovaApiProvider);
      final cats = await api.getCategories();
      if (mounted) setState(() {
        _categories = cats;
        _loadingCategories = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage(imageQuality: 85);
    if (picked.isNotEmpty) {
      setState(() {
        _images.addAll(picked.take(5 - _images.length));
      });
    }
  }

  String? _validate() {
    if (_nameCtrl.text.trim().isEmpty) return 'Le nom du produit est requis';
    if (_nameCtrl.text.trim().length < 3) return 'Le nom doit contenir au moins 3 caractères';
    final price = double.tryParse(_priceCtrl.text.trim());
    if (price == null || price <= 0) return 'Indique un prix valide (supérieur à 0)';
    if (_selectedCategoryId == null) return 'Choisis une catégorie';
    return null;
  }

  Future<void> _submit() async {
    final validationError = _validate();
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    setState(() { _saving = true; _error = null; });

    try {
      final api = ref.read(zovaApiProvider);
      final price = double.parse(_priceCtrl.text.trim());

      final created = await api.createProduct(
        name: _nameCtrl.text.trim(),
        basePrice: price,
        description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        categoryId: _selectedCategoryId,
      );

      final productId = created['id']?.toString() ?? created['data']?['id']?.toString();

      if (productId != null && _images.isNotEmpty) {
        await api.uploadProductImages(productId, _images);
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e, stack) {
      debugPrint('🔴 ERREUR CREATION PRODUIT: $e');
      debugPrint('🔴 STACK: $stack');
      if (mounted) setState(() {
        _error = 'Impossible de créer le produit. Vérifie ta connexion et réessaie.';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZovaColors.bg1,
      appBar: AppBar(
        backgroundColor: ZovaColors.bg1,
        elevation: 0,
        title: const Text('Ajouter un produit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label('Photos du produit'),
            const SizedBox(height: 8),
            _buildImagePicker(),
            const SizedBox(height: 20),

            _label('Nom du produit *'),
            const SizedBox(height: 8),
            _textField(_nameCtrl, 'Ex: Robe wax élégante'),
            const SizedBox(height: 16),

            _label('Description'),
            const SizedBox(height: 8),
            _textField(_descCtrl, 'Décris ton produit...', maxLines: 4),
            const SizedBox(height: 16),

            _label('Prix (\$) *'),
            const SizedBox(height: 8),
            _textField(_priceCtrl, 'Ex: 25.00', keyboardType: const TextInputType.numberWithOptions(decimal: true)),
            const SizedBox(height: 16),

            _label('Catégorie *'),
            const SizedBox(height: 8),
            _buildCategoryDropdown(),

            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: ZovaColors.error.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  const Icon(Icons.error_outline_rounded, color: ZovaColors.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_error!, style: const TextStyle(color: ZovaColors.error, fontSize: 13))),
                ]),
              ),
            ],

            const SizedBox(height: 28),
            GestureDetector(
              onTap: _saving ? null : _submit,
              child: Container(
                width: double.infinity, height: 52,
                decoration: BoxDecoration(gradient: ZovaColors.gradientPrimary, borderRadius: BorderRadius.circular(14)),
                child: Center(child: _saving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Publier le produit', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700))),
              ),
            ),
            const SizedBox(height: 24),
          ]),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600));

  Widget _textField(TextEditingController ctrl, String hint, {int maxLines = 1, TextInputType? keyboardType}) => TextField(
    controller: ctrl,
    maxLines: maxLines,
    keyboardType: keyboardType,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      hintText: hint, hintStyle: TextStyle(color: ZovaColors.text3Dark),
      filled: true, fillColor: ZovaColors.bg2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.bg4)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.bg4)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: ZovaColors.primary, width: 1.5)),
    ),
  );

  Widget _buildImagePicker() => SizedBox(
    height: 90,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        ..._images.asMap().entries.map((entry) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Stack(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: FutureBuilder<Uint8List>(
                future: entry.value.readAsBytes(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return Container(width: 90, height: 90, color: ZovaColors.bg3);
                  }
                  return Image.memory(snapshot.data!, width: 90, height: 90, fit: BoxFit.cover);
                },
              ),
            ),
            Positioned(top: 4, right: 4, child: GestureDetector(
              onTap: () => setState(() => _images.removeAt(entry.key)),
              child: Container(
                width: 20, height: 20,
                decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 14),
              ),
            )),
          ]),
        )),
        if (_images.length < 5)
          GestureDetector(
            onTap: _pickImages,
            child: Container(
              width: 90, height: 90,
              decoration: BoxDecoration(color: ZovaColors.bg2, borderRadius: BorderRadius.circular(12), border: Border.all(color: ZovaColors.bg4)),
              child: const Icon(Icons.add_photo_alternate_outlined, color: ZovaColors.text3Dark, size: 28),
            ),
          ),
      ],
    ),
  );

  Widget _buildCategoryDropdown() {
    if (_loadingCategories) {
      return const SizedBox(height: 48, child: Center(child: CircularProgressIndicator(color: ZovaColors.primary, strokeWidth: 2)));
    }
    return Container(
      decoration: BoxDecoration(color: ZovaColors.bg2, borderRadius: BorderRadius.circular(12), border: Border.all(color: ZovaColors.bg4)),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCategoryId,
          isExpanded: true,
          dropdownColor: ZovaColors.bg2,
          hint: Text('Choisis une catégorie', style: TextStyle(color: ZovaColors.text3Dark)),
          style: const TextStyle(color: Colors.white),
          items: _categories.map((c) => DropdownMenuItem<String>(
            value: c['id'] as String,
            child: Text(c['name'] as String),
          )).toList(),
          onChanged: (val) => setState(() => _selectedCategoryId = val),
        ),
      ),
    );
  }
}
