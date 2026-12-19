import '../../../core/constants/app_constants.dart';

/// Water purifier, dispenser, booster pump, filter, or spare part item.
class Product {
  final String id;
  final String name;
  final String category;
  final double retailPrice;
  final double wholesalePrice;
  final int minTds;
  final int maxTds;
  final String stages;
  final double capacityLiters;
  final int warrantyMonths;
  final double rating;
  final int stock;
  final String imageUrl;
  final String description;
  final List<String> specs;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.retailPrice,
    required this.wholesalePrice,
    required this.minTds,
    required this.maxTds,
    required this.stages,
    required this.capacityLiters,
    required this.warrantyMonths,
    required this.rating,
    required this.stock,
    required this.imageUrl,
    required this.description,
    required this.specs,
  });

  /// Returns 30% lower wholesale price for approved Dealers, otherwise retailPrice.
  double effectivePrice({required bool isApprovedDealer}) {
    return isApprovedDealer ? wholesalePrice : retailPrice;
  }

  /// Minimum order quantity: 5 for approved Dealers (bulk), 1 for Customers.
  int minOrderQty({required bool isApprovedDealer}) {
    return isApprovedDealer ? AppConstants.dealerMinBulkQty : 1;
  }

  bool matchesTds(int tds) => tds >= minTds && tds <= maxTds;

  factory Product.fromMap(Map<String, dynamic> map, {String? docId}) {
    final retail = ((map['retailPrice'] as num?) ?? 0).toDouble();
    final wholesale = ((map['wholesalePrice'] as num?) ??
            (retail * (1 - AppConstants.dealerDiscountRate)))
        .toDouble();

    return Product(
      id: docId ?? (map['id'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'AquaPure Product',
      category: (map['category'] as String?) ?? 'Water Purifiers',
      retailPrice: retail,
      wholesalePrice: wholesale,
      minTds: ((map['minTds'] as num?) ?? 0).toInt(),
      maxTds: ((map['maxTds'] as num?) ?? 2000).toInt(),
      stages: (map['stages'] as String?) ?? 'Multi-Stage',
      capacityLiters: ((map['capacityLiters'] as num?) ?? 0).toDouble(),
      warrantyMonths: ((map['warrantyMonths'] as num?) ?? 12).toInt(),
      rating: ((map['rating'] as num?) ?? 4.5).toDouble(),
      stock: ((map['stock'] as num?) ?? 10).toInt(),
      imageUrl: (map['imageUrl'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      specs: ((map['specs'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'retailPrice': retailPrice,
      'wholesalePrice': wholesalePrice,
      'minTds': minTds,
      'maxTds': maxTds,
      'stages': stages,
      'capacityLiters': capacityLiters,
      'warrantyMonths': warrantyMonths,
      'rating': rating,
      'stock': stock,
      'imageUrl': imageUrl,
      'description': description,
      'specs': specs,
    };
  }
}
