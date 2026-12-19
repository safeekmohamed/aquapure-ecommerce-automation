import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../models/product.dart';

/// Commercial Product Card with pure white studio photo box, high-contrast
/// readable typography, and a larger full-width `#FFC200` `Add to Cart` button.
///
/// Set [expandedCareMode] to `true` for wider/taller recommendation carousels
/// and grids (e.g., on Orders) with 2-line product names and stage details.
class ProductCard extends StatefulWidget {
  final Product product;
  final bool isApprovedDealer;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;
  final bool expandedCareMode;

  const ProductCard({
    super.key,
    required this.product,
    required this.isApprovedDealer,
    required this.onTap,
    required this.onAddToCart,
    this.expandedCareMode = false,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _isWishlisted = false;

  int get _reviewCount {
    final base = widget.product.id.codeUnits.fold<int>(0, (a, b) => a + b);
    return 420 + (base * 17) % 2800;
  }

  String _formatCount(int count) {
    final str = count.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  String _topBadgeLabel() {
    if (widget.isApprovedDealer) return 'DEALER 30% OFF';
    if (widget.product.rating >= 4.8) return 'BESTSELLER';
    return 'AquaPure PRO';
  }

  Color _topBadgeColor() {
    if (widget.isApprovedDealer) return AppTheme.successGreen;
    if (widget.product.rating >= 4.8) return AppTheme.aquaPrimary;
    return const Color(0xFF0F172A);
  }

  String _shortSpecTag(Product p) {
    if (p.capacityLiters >= 1000) {
      return '${(p.capacityLiters / 1000).round()}K L Filter';
    }
    if (p.capacityLiters > 0) {
      final cap = p.capacityLiters == p.capacityLiters.roundToDouble()
          ? '${p.capacityLiters.toInt()}L'
          : '${p.capacityLiters}L';
      if (p.category == 'Copper RO') return '$cap Copper';
      if (p.category == 'Water Dispensers') return '$cap Chiller';
      return '$cap RO+UV';
    }
    final firstStage = p.stages.split(' ').take(2).join(' ');
    return firstStage.isNotEmpty ? firstStage : p.category;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final product = widget.product;
    final care = widget.expandedCareMode;
    final sellingPrice =
        product.effectivePrice(isApprovedDealer: widget.isApprovedDealer);
    final mrp = widget.isApprovedDealer
        ? product.retailPrice
        : (product.retailPrice * 1.35).roundToDouble();
    final discountPct = widget.isApprovedDealer ? 30 : 26;
    final heroTag = 'product-hero-${product.id}${care ? '-care' : ''}';

    final primaryText = isDark ? AppTheme.darkTextPrimary : const Color(0xFF0F172A);
    final mutedText = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF475569);

    return Material(
      color: isDark ? AppTheme.darkBgEnd : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : const Color(0xFFE2E8F0),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pure White Studio Product Photo Showcase Box
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: SizedBox(
                  height: care ? 150 : 128,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          color: Colors.white,
                          padding: const EdgeInsets.all(8),
                          child: Hero(
                            tag: heroTag,
                            child: Image.network(
                              product.imageUrl,
                              fit: BoxFit.contain,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return const Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.aquaPrimary,
                                    ),
                                  ),
                                );
                              },
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(
                                  Icons.water_drop,
                                  size: 48,
                                  color: Color(0xFF0284C7),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 7,
                        left: 7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _topBadgeColor(),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            _topBadgeLabel(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: InkWell(
                          onTap: () =>
                              setState(() => _isWishlisted = !_isWishlisted),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? Colors.black.withValues(alpha: 0.55)
                                  : Colors.white.withValues(alpha: 0.94),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Icon(
                              _isWishlisted
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 14,
                              color: _isWishlisted
                                  ? const Color(0xFFEC4899)
                                  : (isDark
                                      ? Colors.white70
                                      : const Color(0xFF475569)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Card Text, Pricing & Large Easy-to-Tap CTA Button
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    care ? 12 : 10,
                    7,
                    care ? 12 : 10,
                    9,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: care ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: primaryText,
                        ),
                      ),
                      if (care) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${product.stages} • ${product.warrantyMonths}M Warranty',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: mutedText,
                          ),
                        ),
                      ],
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.successGreen,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  product.rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.star_rounded,
                                  size: 11,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '(${_formatCount(_reviewCount)})',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: mutedText,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _shortSpecTag(product),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? AppTheme.aquaMint
                                    : AppTheme.aquaPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              AppFormatters.inr(sellingPrice),
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: primaryText,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              AppFormatters.inr(mrp),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.lineThrough,
                                color: mutedText,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$discountPct% off',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.successGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 38,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.aquaPrimary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: widget.onAddToCart,
                          icon: const Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 15,
                          ),
                          label: const Text(
                            'Add to Cart',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
