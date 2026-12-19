import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/product_seed_data.dart';

/// Loads 52 AquaPure products directly from `assets/data/products.json`
/// (with `ProductSeedData.items` offline fallback) and overwrites the
/// Firestore `products` collection with the latest Cloudinary image URLs.
class ProductSeederService {
  static const int currentSeedVersion = 8;
  static const String productsAssetPath = 'assets/data/products.json';

  final FirebaseFirestore _firestore;

  ProductSeederService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Loads product maps from bundled `assets/data/products.json`, falling back
  /// to `ProductSeedData.items` if the asset cannot be decoded.
  static Future<List<Map<String, dynamic>>> loadSeedItems() async {
    try {
      final raw = await rootBundle.loadString(productsAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final items = decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(growable: false);
        if (items.isNotEmpty) {
          return items;
        }
      }
    } catch (_) {
      // Fall back cleanly to static dart seed data
    }
    return ProductSeedData.items;
  }

  /// Force-synchronizes all 52 products from `assets/data/products.json` into
  /// Firestore `products` on startup so stale URLs/caches are overwritten.
  Future<bool> seedIfEmpty({bool forceSync = true}) async {
    final collection = _firestore.collection(AppConstants.productsCollection);
    final seedItems = await loadSeedItems();
    final newIds = seedItems.map((e) => e['id'] as String).toSet();

    final existingAll = await collection.get();
    if (!forceSync && existingAll.docs.isNotEmpty) {
      final firstData = existingAll.docs.first.data();
      final version = (firstData['seedVersion'] as num?)?.toInt() ?? 1;
      final firstUrl = (firstData['imageUrl'] as String?) ?? '';
      if (version >= currentSeedVersion &&
          firstUrl.contains('res.cloudinary.com')) {
        return false;
      }
    }

    final batch = _firestore.batch();

    // Remove legacy seed docs (`aqua-*`) whose IDs changed across schema revisions
    for (final doc in existingAll.docs) {
      if (doc.id.startsWith('aqua-') && !newIds.contains(doc.id)) {
        batch.delete(doc.reference);
      }
    }

    for (final item in seedItems) {
      final docRef = collection.doc(item['id'] as String);
      batch.set(
        docRef,
        {
          ...item,
          'seedVersion': currentSeedVersion,
          'seededAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();
    return true;
  }
}
