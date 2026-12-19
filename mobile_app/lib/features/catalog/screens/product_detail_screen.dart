import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/pinch_zoom_lightbox.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart_checkout/providers/cart_provider.dart';
import '../../cart_checkout/screens/checkout_screen.dart';
import '../models/product.dart';
import '../providers/catalog_provider.dart';
import '../widgets/product_card.dart';

/// Full-Width Commercial Product Detail Screen:
/// - `100%` edge-to-edge width (`padding: EdgeInsets.all(16)`, zero outer maxWidth)
/// - Desktop/Tablet (`>= 850px`): Sticky Left Image Column (`flex: 42`, fixed
///   viewport height with 85%-fill showcase, overlaid bottom angle thumbnails,
///   and pinned 54px `ADD TO CART` + `BUY NOW` row) + Independently Scrollable
///   Right Details Column (`flex: 58` with Pricing/Dealer pricing, Stepper,
///   Available Offers, Pincode Check, Specifications Table, Verified Reviews,
///   and Similar & Related Products)
/// - Mobile (`< 850px`): Vertical stack with pinned bottom CTA bar
class ProductDetailScreen extends StatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final TextEditingController _pincodeController =
      TextEditingController(text: '600008');
  late int _quantity;
  bool _qtyInitialized = false;
  int _selectedThumb = 0;
  String _pincodeStatus =
      'Free delivery & installation by Tomorrow at 600008';

  static const List<String> _viewBadges = [
    'Front View',
    'Copper/Mineral Tank View',
    'Filter Stage View',
    'Wall-Mount Dimension View',
  ];

  static const List<String> _thumbShortLabels = [
    'Front',
    'Tank',
    'Stages',
    'Dimensions',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_qtyInitialized) {
      final isDealer =
          context.read<AuthProvider>().user?.isApprovedDealer ?? false;
      _quantity = widget.product.minOrderQty(isApprovedDealer: isDealer);
      _qtyInitialized = true;
    }
  }

  @override
  void dispose() {
    _pincodeController.dispose();
    super.dispose();
  }

  int get _reviewCount {
    final base = widget.product.id.codeUnits.fold<int>(0, (a, b) => a + b);
    return 420 + (base * 17) % 2800;
  }

  void _checkPincode() {
    final pin = _pincodeController.text.trim();
    if (pin.length != 6 || int.tryParse(pin) == null) {
      setState(() => _pincodeStatus = 'Enter a valid 6-digit pincode.');
      return;
    }
    setState(() {
      _pincodeStatus = 'Free delivery & installation by Tomorrow at $pin';
    });
  }

  void _addToCart({bool goToCheckout = false}) {
    final addedQty = context
        .read<CartProvider>()
        .addProduct(widget.product, quantity: _quantity);

    if (goToCheckout) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CheckoutScreen()),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added ${widget.product.name} (Qty: $addedQty) to cart'),
        backgroundColor: AppTheme.successGreen,
      ),
    );
  }

  List<Product> _relatedProducts(CatalogProvider catalog) {
    final sameCat = catalog.allProducts
        .where(
          (p) =>
              p.id != widget.product.id &&
              p.category == widget.product.category,
        )
        .toList();
    if (sameCat.length >= 4) {
      return sameCat.take(4).toList();
    }
    final others = catalog.allProducts
        .where(
          (p) =>
              p.id != widget.product.id &&
              p.category != widget.product.category,
        )
        .toList();
    return [...sameCat, ...others].take(4).toList();
  }

  Widget _buildShowcaseCard(
    String heroTag,
    bool isApprovedDealer,
    bool isDark,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkBgEnd : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: () => PinchZoomLightbox.open(
              context,
              imageUrl: widget.product.imageUrl,
              title: widget.product.name,
              category: widget.product.category,
              heroTag: heroTag,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 72),
                child: Hero(
                  tag: heroTag,
                  child: Image.network(
                    widget.product.imageUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.aquaPrimary,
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
          ),
          // Top-left active view badge
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withValues(alpha: 0.84),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                _viewBadges[_selectedThumb],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          // Top-right Dealer badge & Pinch-to-Zoom hint
          Positioned(
            top: 10,
            right: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (isApprovedDealer)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreen,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'DEALER 30% OFF',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                GestureDetector(
                  onTap: () => PinchZoomLightbox.open(
                    context,
                    imageUrl: widget.product.imageUrl,
                    title: widget.product.name,
                    category: widget.product.category,
                    heroTag: heroTag,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.pinch_rounded,
                          color: Colors.white,
                          size: 13.5,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Zoom',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Compact horizontal angle thumbnails overlaid near bottom of image card
          Positioned(
            left: 10,
            right: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0F172A).withValues(alpha: 0.86)
                    : Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : const Color(0xFFE2E8F0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(_viewBadges.length, (idx) {
                  final active = idx == _selectedThumb;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: idx == _viewBadges.length - 1 ? 0 : 6,
                      ),
                      child: InkWell(
                        onTap: () => setState(() => _selectedThumb = idx),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: active
                                ? AppTheme.aquaPrimary.withValues(alpha: 0.10)
                                : Colors.transparent,
                            border: Border.all(
                              color: active
                                  ? AppTheme.aquaPrimary
                                  : (isDark
                                      ? Colors.white24
                                      : const Color(0xFFE2E8F0)),
                              width: active ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 28,
                                height: 28,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(5),
                                  child: Container(
                                    color: Colors.white,
                                    padding: const EdgeInsets.all(2),
                                    child: Image.network(
                                      widget.product.imageUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.water_drop,
                                        size: 20,
                                        color: Color(0xFF0284C7),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  _thumbShortLabels[idx],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: active
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: active
                                        ? (isDark
                                            ? AppTheme.aquaMint
                                            : AppTheme.aquaPrimary)
                                        : (isDark
                                            ? AppTheme.darkTextSecondary
                                            : const Color(0xFF475569)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDualCtaButtons() {
    return SizedBox(
      height: 54,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.ctaOrange,
                foregroundColor: Colors.white,
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => _addToCart(),
              icon: const Icon(Icons.shopping_cart_outlined, size: 20),
              label: const Text(
                'ADD TO CART',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.ctaOrange,
                foregroundColor: Colors.white,
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => _addToCart(goToCheckout: true),
              icon: const Icon(Icons.flash_on_rounded, size: 20),
              label: const Text(
                'BUY NOW',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<_SpecTableRow> _technicalSpecs(Product p) {
    final tankText = p.capacityLiters <= 0
        ? 'Direct Tankless Flow'
        : (p.capacityLiters >= 100
            ? '${p.capacityLiters.toInt()} Liters Rated Life'
            : '${p.capacityLiters == p.capacityLiters.roundToDouble() ? p.capacityLiters.toInt() : p.capacityLiters} Liters Storage');

    final String pumpSpec;
    final String dimensionsSpec;
    switch (p.category) {
      case 'Water Dispensers':
      case 'Dispensers':
        pumpSpec = 'Auto-Suction Compressor Cooling System';
        dimensionsSpec = '310 × 330 × 980 mm • 14.2 kg';
        break;
      case 'Booster Pumps':
        pumpSpec = 'Heavy-Duty Copper Winding Diaphragm Motor';
        dimensionsSpec = '210 × 115 × 120 mm • 2.3 kg';
        break;
      case 'Filters & Spares':
      case 'Filters':
      case 'Spares':
        pumpSpec = 'Universal 1/4" Quick-Connect Line Compatible';
        dimensionsSpec = '254 × 64 × 64 mm • 0.65 kg';
        break;
      default:
        pumpSpec = '24V DC 75/100 GPD Pure Copper Booster Pump';
        dimensionsSpec = '380 × 275 × 510 mm • 8.4 kg';
    }

    return [
      _SpecTableRow('Purification Technology', p.stages),
      _SpecTableRow('Tank Capacity', tankText),
      _SpecTableRow('Input Water TDS', '${p.minTds}–${p.maxTds} PPM'),
      _SpecTableRow('Booster Pump', pumpSpec),
      _SpecTableRow('Dimensions & Weight', dimensionsSpec),
      _SpecTableRow(
        'Warranty Coverage',
        '${p.warrantyMonths} Months Onsite Warranty',
      ),
    ];
  }

  Widget _buildAvailableOffersCard(bool isDark) {
    const offers = [
      (
        'Partner Offer',
        'Flat 30% Off on Dealer Bulk Orders (Min 5 Qty)',
      ),
      (
        'Bank Offer',
        '10% Instant Discount on UPI & Cards',
      ),
      (
        'Installation Benefit',
        'Free Installation + 1st Service Worth ₹1,200 Free',
      ),
    ];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.local_offer_rounded,
                size: 18,
                color: AppTheme.successGreen,
              ),
              SizedBox(width: 7),
              Text(
                'Available Offers',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...offers.map(
            (offer) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.sell_rounded,
                      size: 15,
                      color: AppTheme.successGreen,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: isDark
                              ? AppTheme.darkTextPrimary
                              : const Color(0xFF0F172A),
                        ),
                        children: [
                          TextSpan(
                            text: '${offer.$1}: ',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(text: offer.$2),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecificationsTableCard(bool isDark) {
    final rows = _technicalSpecs(widget.product);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.settings_suggest_rounded,
                size: 18,
                color: AppTheme.aquaPrimary,
              ),
              SizedBox(width: 7),
              Text(
                'Technical Specifications',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Table(
              border: TableBorder.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : const Color(0xFFE2E8F0),
              ),
              columnWidths: const {
                0: FlexColumnWidth(4),
                1: FlexColumnWidth(5),
              },
              children: List.generate(rows.length, (i) {
                final row = rows[i];
                final zebraColor = i.isEven
                    ? (isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : const Color(0xFFF8FAFC))
                    : Colors.transparent;
                return TableRow(
                  decoration: BoxDecoration(color: zebraColor),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(
                        row.label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppTheme.darkTextSecondary
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(
                        row.value,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppTheme.darkTextPrimary
                              : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingsSummaryCard(bool isDark) {
    final bars = [
      (5, 0.72, AppTheme.successGreen),
      (4, 0.18, AppTheme.successGreen),
      (3, 0.06, const Color(0xFF0284C7)),
      (2, 0.03, AppTheme.ctaOrange),
      (1, 0.01, Colors.redAccent),
    ];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.verified_rounded,
                size: 18,
                color: AppTheme.successGreen,
              ),
              SizedBox(width: 7),
              Text(
                'Verified Buyer Ratings & Reviews',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.successGreen.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.product.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.successGreen,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.star_rounded,
                          color: AppTheme.successGreen,
                          size: 24,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$_reviewCount Verified',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppTheme.darkTextSecondary
                            : const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: bars.map((bar) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2.5),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              '${bar.$1}★',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: bar.$2,
                                minHeight: 6,
                                backgroundColor: isDark
                                    ? Colors.white12
                                    : const Color(0xFFE2E8F0),
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(bar.$3),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 32,
                            child: Text(
                              '${(bar.$2 * 100).round()}%',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppTheme.darkTextSecondary
                                    : const Color(0xFF475569),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsColumn(
    double unitPrice,
    double mrp,
    bool isApprovedDealer,
    int minQty,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.aquaPrimary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      widget.product.category,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppTheme.aquaMint : AppTheme.aquaPrimary,
                      ),
                    ),
                  ),
                  if (isApprovedDealer) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Dealer Wholesale Pricing',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.successGreen,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                widget.product.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreen,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.product.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.star_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$_reviewCount Ratings & ${(_reviewCount * 0.3).round()} Reviews',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    AppFormatters.inr(unitPrice),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppFormatters.inr(mrp),
                    style: TextStyle(
                      fontSize: 15,
                      decoration: TextDecoration.lineThrough,
                      color: isDark
                          ? AppTheme.darkTextSecondary
                          : Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isApprovedDealer ? '30% DEALER OFF' : '26% OFF',
                    style: const TextStyle(
                      color: AppTheme.successGreen,
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Free delivery & installation',
                style: TextStyle(
                  color: AppTheme.successGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    'Quantity:',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDark ? Colors.white24 : Colors.grey.shade300,
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _quantity > minQty
                              ? () => setState(() => _quantity--)
                              : null,
                          icon: const Icon(Icons.remove_rounded, size: 18),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '$_quantity',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() => _quantity++),
                          icon: const Icon(Icons.add_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                  if (isApprovedDealer) ...[
                    const SizedBox(width: 10),
                    Text(
                      'Min bulk: $minQty',
                      style: const TextStyle(
                        color: AppTheme.successGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Text(
                widget.product.description,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(height: 1.45),
              ),
              const Divider(height: 22),
              _CheckSpecLine(
                'TDS Controller ${widget.product.minTds}–${widget.product.maxTds} PPM',
              ),
              _CheckSpecLine(widget.product.stages),
              _CheckSpecLine(
                '${widget.product.warrantyMonths} Months Onsite Warranty',
              ),
              ...widget.product.specs.map(_CheckSpecLine.new),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildAvailableOffersCard(isDark),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Check Delivery & Technician Availability',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pincodeController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: 'Enter 6-digit pincode',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: _checkPincode,
                    child: const Text('Check'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _pincodeStatus,
                style: const TextStyle(
                  color: AppTheme.successGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildSpecificationsTableCard(isDark),
        const SizedBox(height: 12),
        _buildRatingsSummaryCard(isDark),
      ],
    );
  }

  Widget _buildSimilarProductsSection(
    List<Product> related,
    bool isApprovedDealer,
    bool isDesktop,
  ) {
    if (related.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Row(
          children: [
            const Icon(
              Icons.auto_awesome_mosaic_rounded,
              color: AppTheme.aquaPrimary,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Similar & Related Products',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: isDesktop ? 17.5 : 16,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final crossAxisCount = width >= 580 ? 4 : 2;
            final extent = width >= 580 ? 318.0 : 314.0;
            final spacing = width >= 580 ? 12.0 : 12.0;

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: related.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: spacing,
                mainAxisSpacing: spacing,
                mainAxisExtent: extent,
              ),
              itemBuilder: (context, idx) {
                final item = related[idx];
                return ProductCard(
                  product: item,
                  isApprovedDealer: isApprovedDealer,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProductDetailScreen(product: item),
                    ),
                  ),
                  onAddToCart: () {
                    final qty =
                        context.read<CartProvider>().addProduct(item);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${item.name} added (Qty: $qty)'),
                        backgroundColor: AppTheme.successGreen,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final catalog = context.watch<CatalogProvider>();
    final isApprovedDealer = user?.isApprovedDealer ?? false;
    final minQty = widget.product.minOrderQty(isApprovedDealer: isApprovedDealer);
    final unitPrice =
        widget.product.effectivePrice(isApprovedDealer: isApprovedDealer);
    final mrp = isApprovedDealer
        ? widget.product.retailPrice
        : (widget.product.retailPrice * 1.35).roundToDouble();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final heroTag = 'product-hero-${widget.product.id}';
    final isDesktop = MediaQuery.sizeOf(context).width >= 850;
    final related = _relatedProducts(catalog);

    if (_quantity < minQty) {
      _quantity = minQty;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.product.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Pinch-to-Zoom',
            icon: const Icon(Icons.zoom_in_rounded),
            onPressed: () => PinchZoomLightbox.open(
              context,
              imageUrl: widget.product.imageUrl,
              title: widget.product.name,
              category: widget.product.category,
              heroTag: heroTag,
            ),
          ),
        ],
      ),
      body: isDesktop
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 42,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _buildShowcaseCard(
                            heroTag,
                            isApprovedDealer,
                            isDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildDualCtaButtons(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 58,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildDetailsColumn(
                            unitPrice,
                            mrp,
                            isApprovedDealer,
                            minQty,
                            isDark,
                          ),
                          _buildSimilarProductsSection(
                            related,
                            isApprovedDealer,
                            true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 360,
                    child: _buildShowcaseCard(
                      heroTag,
                      isApprovedDealer,
                      isDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildDetailsColumn(
                    unitPrice,
                    mrp,
                    isApprovedDealer,
                    minQty,
                    isDark,
                  ),
                  _buildSimilarProductsSection(
                    related,
                    isApprovedDealer,
                    false,
                  ),
                ],
              ),
            ),
      bottomNavigationBar: isDesktop
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkBgEnd : Colors.white,
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.grey.shade200,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: _buildDualCtaButtons(),
              ),
            ),
    );
  }
}

class _SpecTableRow {
  final String label;
  final String value;

  const _SpecTableRow(this.label, this.value);
}

class _CheckSpecLine extends StatelessWidget {
  final String text;

  const _CheckSpecLine(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        children: [
          const Icon(
            Icons.check_rounded,
            size: 17,
            color: AppTheme.successGreen,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
