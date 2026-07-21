import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zova_app/core/api/zova_api.dart';
import 'package:zova_app/features/commerce/presentation/screens/product_model.dart';

final productServiceProvider = Provider((ref) => ProductService(ref.read(zovaApiProvider)));

class ProductService {
  final ZovaApi _api;
  ProductService(this._api);

  // ── Liste publique ──────────────────────────────────────────
  Future<Map<String, dynamic>> getProducts({
    String? category,
    String? search,
    double? minPrice,
    double? maxPrice,
    int page = 1,
    int limit = 20,
    String sort = 'created_at_desc',
  }) async {
    return await _api.getProductsList(
      category: category,
      search: search,
      minPrice: minPrice,
      maxPrice: maxPrice,
      page: page,
      limit: limit,
      sort: sort,
    );
  }

  // ── Détail produit ──────────────────────────────────────────
  Future<Product> getProduct(String id) async {
    final data = await _api.getProductDetail(id);
    return Product.fromJson(data);
  }

  // ── Créer un produit ────────────────────────────────────────
  Future<Product> createProduct({
    required String name,
    required double basePrice,
    String? description,
    String? categoryId,
    List<String> tags = const [],
    List<Map<String, dynamic>> variants = const [],
  }) async {
    final data = await _api.createProduct(
      name: name,
      basePrice: basePrice,
      description: description,
      categoryId: categoryId,
      tags: tags,
      variants: variants,
    );
    return Product.fromJson(data);
  }

  // ── Modifier un produit ─────────────────────────────────────
  Future<Product> updateProduct(String id, Map<String, dynamic> data) async {
    final result = await _api.updateProduct(id, data);
    return Product.fromJson(result);
  }

  // ── Supprimer un produit ────────────────────────────────────
  Future<void> deleteProduct(String id) async {
    await _api.deleteProduct(id);
  }

  // ── Uploader des images ─────────────────────────────────────
  Future<List<dynamic>> uploadImages(String productId, List<File> files) async {
    return await _api.uploadProductImages(productId, files);
  }

  // ── Ajouter une variante ────────────────────────────────────
  Future<Map<String, dynamic>> addVariant(
    String productId,
    Map<String, dynamic> variant,
  ) async {
    return await _api.addProductVariant(productId, variant);
  }
}