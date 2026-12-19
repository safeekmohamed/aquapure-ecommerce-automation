import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pending_dealer_banner.dart';
import '../../../core/widgets/staggered_item.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart_checkout/providers/cart_provider.dart';
import '../../service_desk/screens/service_desk_screen.dart';
import '../providers/catalog_provider.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

/// Design #1 Catalog Screen featuring:
/// - Clean horizontal Category Strip (`All`, `RO Purifiers`, `Copper RO`, `Water Dispensers`, `Booster Pumps`, `Filters & Spares`)
/// - Royal Blue (`#1E3A8A` -> `#2874F0`) Hero Banner
/// - Flipkart-style Sort Pills & Quick Filter Chips toolbar
/// - 4-col desktop / 3-col tablet / 2-col mobile Product Grid
class CatalogScreen extends StatefulWidget {
  final VoidCallback? onOpenDealerPortal;

  const CatalogScreen({super.key, this.onOpenDealerPortal});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final PageController _heroController = PageController();
  Timer? _heroTimer;
  int _heroIndex = 0;

  static const List<_HeroBannerData> _heroes = [
    _HeroBannerData(
      headline: 'BIG SAVING DAYS • UP TO 45% OFF',
      subtitle:
          '100% Pure Copper + Alkaline RO • Free Installation & 1-Year Warranty',
      ctaLabel: 'Shop Now',
      imageUrl:
          'https://res.cloudinary.com/ehljk2aw/image/upload/v1797600075/aquapure_flipkart_52/aqua-cr-01.jpg',
      actionType: _HeroAction.filterRo,
    ),
    _HeroBannerData(
      headline: 'FREE DOORSTEP TDS CHECK & AMC VISIT',
      subtitle:
          'Certified AquaPure Technicians • Same-Day Service Across India',
      ctaLabel: 'Book Service',
      imageUrl:
          'https://res.cloudinary.com/ehljk2aw/image/upload/v1797600359/aquapure_flipkart_52/aqua-fs-01.jpg',
      actionType: _HeroAction.openService,
    ),
    _HeroBannerData(
      headline: 'DEALER B2B PORTAL • FLAT 30% OFF',
      subtitle:
          'Bulk Wholesale Pricing (Min Qty 5) • Instant GST Tax Invoices',
      ctaLabel: 'Dealer Portal',
      imageUrl:
          'https://res.cloudinary.com/ehljk2aw/image/upload/v1797600283/aquapure_flipkart_52/aqua-bp-02.jpg',
      actionType: _HeroAction.openDealer,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _heroTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_heroController.hasClients) return;
      final next = (_heroIndex + 1) % _heroes.length;
      _heroController.animateToPage(
        next,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    _heroController.dispose();
    super.dispose();
  }

  List<_CategoryChipItem> _categoryItems() {
    return const [
      _CategoryChipItem(
        label: 'All',
        filterKey: 'All',
        icon: Icons.apps_rounded,
        color: Color(0xFF0284C7),
      ),
      _CategoryChipItem(
        label: 'RO Purifiers',
        filterKey: 'RO Purifiers',
        icon: Icons.water_drop_rounded,
        color: AppTheme.aquaPrimary,
      ),
      _CategoryChipItem(
        label: 'UV+UF',
        filterKey: 'UV+UF',
        icon: Icons.wb_sunny_rounded,
        color: Color(0xFF0EA5E9),
      ),
      _CategoryChipItem(
        label: 'Copper RO',
        filterKey: 'Copper RO',
        icon: Icons.auto_awesome_rounded,
        color: Color(0xFF0369A1),
      ),
      _CategoryChipItem(
        label: 'Dispensers',
        filterKey: 'Dispensers',
        icon: Icons.local_drink_rounded,
        color: Color(0xFF0284C7),
      ),
      _CategoryChipItem(
        label: 'Booster Pumps',
        filterKey: 'Booster Pumps',
        icon: Icons.speed_rounded,
        color: AppTheme.ctaOrange,
      ),
      _CategoryChipItem(
        label: 'Filter Kits',
        filterKey: 'Filter Kits',
        icon: Icons.filter_alt_rounded,
        color: AppTheme.successGreen,
      ),
      _CategoryChipItem(
        label: 'Spares',
        filterKey: 'Spares',
        icon: Icons.build_rounded,
        color: Color(0xFF0EA5E9),
      ),
    ];
  }

  void _handleHeroTap(_HeroBannerData hero, CatalogProvider catalog) {
    switch (hero.actionType) {
      case _HeroAction.filterRo:
        catalog.setCategory('RO Purifiers');
        break;
      case _HeroAction.openService:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const ServiceDeskScreen(asPage: true),
          ),
        );
        break;
      case _HeroAction.openDealer:
        widget.onOpenDealerPortal?.call();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final catalog = context.watch<CatalogProvider>();
    final isApprovedDealer = user?.isApprovedDealer ?? false;
    final isPendingDealer = user?.isPendingDealer ?? false;
    final products =
        catalog.filteredProductsFor(isApprovedDealer: isApprovedDealer);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 800;
    final hPad = isDesktop ? 24.0 : 12.0;

    return RefreshIndicator(
      onRefresh: catalog.refreshAndReseed,
      child: CustomScrollView(
        slivers: [
          if (isPendingDealer)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: isDesktop ? 12 : 0),
                child: const PendingDealerBanner(),
              ),
            ),
          // Row 3: Compact Horizontal Category Ribbon (height 76px)
          SliverToBoxAdapter(
            child: Container(
              width: double.infinity,
              height: 76,
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkBgEnd : Colors.white,
                border: Border(
                  bottom: BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final activeBlue =
                      isDark ? AppTheme.aquaMint : const Color(0xFF0284C7);
                  final surfaceColor =
                      isDark ? AppTheme.darkBgEnd : Colors.white;
                  final tiles = _categoryItems().map((item) {
                    final selected = catalog.selectedCategory == item.filterKey;
                    return InkWell(
                      onTap: () => catalog.setCategory(item.filterKey),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: selected
                                    ? item.color
                                    : item.color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                item.icon,
                                size: 19,
                                color: selected ? Colors.white : item.color,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: selected
                                    ? activeBlue
                                    : (isDark
                                        ? AppTheme.darkTextPrimary
                                        : const Color(0xFF0F172A)),
                              ),
                            ),
                            const SizedBox(height: 3),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              height: 2.5,
                              width: selected ? 26 : 0,
                              decoration: BoxDecoration(
                                color: activeBlue,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList();

                  if (constraints.maxWidth >= 820) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: tiles,
                      ),
                    );
                  }

                  return Stack(
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(10, 0, 36, 0),
                        child: Row(
                          children: tiles
                              .map((t) => Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: t,
                                  ))
                              .toList(),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: Container(
                            width: 40,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 4),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [
                                  surfaceColor.withValues(alpha: 0.0),
                                  surfaceColor.withValues(alpha: 0.94),
                                  surfaceColor,
                                ],
                              ),
                            ),
                            child: Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: isDark
                                  ? Colors.white70
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          // Royal Blue Hero Banner (Compact: 165px desktop / 130px mobile)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 2),
              child: Column(
                children: [
                  SizedBox(
                    height: isDesktop ? 165 : 130,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: PageView.builder(
                        controller: _heroController,
                        itemCount: _heroes.length,
                        onPageChanged: (idx) =>
                            setState(() => _heroIndex = idx),
                        itemBuilder: (context, idx) {
                          final hero = _heroes[idx];
                          return _RoyalBlueHeroBanner(
                            hero: hero,
                            onAction: () => _handleHeroTap(hero, catalog),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_heroes.length, (i) {
                      final active = i == _heroIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: active ? 20 : 7,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: active
                              ? AppTheme.aquaPrimary
                              : (isDark
                                  ? Colors.white38
                                  : Colors.grey.shade500),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
          // Active Filter Summary Strip (shown only when filters are active)
          if (catalog.hasActiveFilters)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 2),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (catalog.sortOption != ProductSortOption.popularity)
                      Chip(
                        label: Text(
                          catalog.sortOption.label,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onDeleted: () =>
                            catalog.setSortOption(ProductSortOption.popularity),
                      ),
                    if (catalog.dealerWholesaleOnly)
                      Chip(
                        label: const Text(
                          'Dealer Wholesale Only',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onDeleted: catalog.toggleDealerWholesaleOnly,
                      ),
                    if (catalog.inStockOnly)
                      Chip(
                        label: const Text(
                          'In Stock',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onDeleted: catalog.toggleInStockOnly,
                      ),
                    if (catalog.underTenThousand)
                      Chip(
                        label: const Text(
                          'Under ₹10,000',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onDeleted: catalog.toggleUnderTenThousand,
                      ),
                    if (catalog.roUvCopperOnly)
                      Chip(
                        label: const Text(
                          'RO + UV + Copper',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onDeleted: catalog.toggleRoUvCopperOnly,
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.clear_rounded, size: 15),
                      label: const Text(
                        'Clear All',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: catalog.clearAllFilters,
                    ),
                  ],
                ),
              ),
            ),
          // Section Header
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 10),
              child: Wrap(
                spacing: 10,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          catalog.selectedCategory == 'All'
                              ? 'Featured Purifiers & Spares'
                              : catalog.selectedCategory,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontSize: isDesktop ? 17 : 15.5,
                                  ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.aquaPrimary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${products.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (isApprovedDealer)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Dealer Wholesale (-30% • Min 5)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.successGreen,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (catalog.isLoading && products.isEmpty)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (products.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.search_off_rounded, size: 48),
                    const SizedBox(height: 8),
                    const Text('No products match your selected filters.'),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: catalog.clearAllFilters,
                      child: const Text('Reset All Filters'),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverLayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.crossAxisExtent;
                final crossAxisCount = width >= 1100
                    ? 4
                    : width >= 700
                        ? 3
                        : 2;
                final extent = width >= 1100
                    ? 294.0
                    : width >= 700
                        ? 290.0
                        : 286.0;
                final spacing = width >= 1100
                    ? 14.0
                    : width >= 700
                        ? 12.0
                        : 10.0;

                return SliverPadding(
                  padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 24),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: spacing,
                      mainAxisSpacing: spacing,
                      mainAxisExtent: extent,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final product = products[index];
                        return StaggeredItem(
                          index: index,
                          child: ProductCard(
                            product: product,
                            isApprovedDealer: isApprovedDealer,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ProductDetailScreen(product: product),
                              ),
                            ),
                            onAddToCart: () {
                              final qty = context
                                  .read<CartProvider>()
                                  .addProduct(product);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${product.name} added (Qty: $qty)',
                                  ),
                                  backgroundColor: AppTheme.successGreen,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                          ),
                        );
                      },
                      childCount: products.length,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _RoyalBlueHeroBanner extends StatelessWidget {
  final _HeroBannerData hero;
  final VoidCallback onAction;

  const _RoyalBlueHeroBanner({required this.hero, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 600;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF0284C7)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: CircleAvatar(
              radius: 95,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Positioned(
            right: 85,
            bottom: -55,
            child: CircleAvatar(
              radius: 65,
              backgroundColor: AppTheme.brandYellow.withValues(alpha: 0.14),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 22 : 14,
              vertical: 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        hero.headline,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hero.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.94),
                          fontSize: isWide ? 12.5 : 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: onAction,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.ctaOrange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                        child: Text(
                          hero.ctaLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: isWide ? 122 : 84,
                  height: isWide ? 122 : 96,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(5),
                      child: Image.network(
                        hero.imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(
                            Icons.water_drop,
                            size: 38,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChipItem {
  final String label;
  final String filterKey;
  final IconData icon;
  final Color color;

  const _CategoryChipItem({
    required this.label,
    required this.filterKey,
    required this.icon,
    required this.color,
  });
}

enum _HeroAction { filterRo, openService, openDealer }

class _HeroBannerData {
  final String headline;
  final String subtitle;
  final String ctaLabel;
  final String imageUrl;
  final _HeroAction actionType;

  const _HeroBannerData({
    required this.headline,
    required this.subtitle,
    required this.ctaLabel,
    required this.imageUrl,
    required this.actionType,
  });
}
