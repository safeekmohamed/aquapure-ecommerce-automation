import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/staggered_item.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart_checkout/providers/cart_provider.dart';
import '../../catalog/providers/catalog_provider.dart';
import '../../catalog/screens/product_detail_screen.dart';
import '../../catalog/widgets/product_card.dart';

/// 100% Full-Width TDS AI Water Recommender Dashboard:
/// - Desktop (`>= 850px`): 2-Column Split (`flex: 4` Water TDS Analyzer Card
///   with arc gauge, presets, source & family size slider; `flex: 8` AI
///   Diagnosis Banner + 3-column Recommended Purifiers grid)
/// - Mobile (`< 850px`): Stacked full-width layout (`14px` padding)
class TdsRecommenderScreen extends StatefulWidget {
  final bool asPage;

  const TdsRecommenderScreen({super.key, this.asPage = false});

  @override
  State<TdsRecommenderScreen> createState() => _TdsRecommenderScreenState();
}

class _TdsRecommenderScreenState extends State<TdsRecommenderScreen> {
  double _tdsValue = 350;
  double _familySize = 4;
  String _waterSource = 'Municipal';
  final _tdsTextController = TextEditingController(text: '350');

  static const List<String> _sources = [
    'Municipal',
    'Mixed',
    'Borewell',
    'Tanker',
  ];

  @override
  void dispose() {
    _tdsTextController.dispose();
    super.dispose();
  }

  void _updateTds(double next, {String? source}) {
    final clamped = next.clamp(0, 2500).toDouble();
    setState(() {
      _tdsValue = clamped;
      if (source != null) _waterSource = source;
      _tdsTextController.text = clamped.round().toString();
    });
  }

  _TdsDiagnosis _diagnose(int tds) {
    final minTankLiters = (_familySize * 2.5).ceil().clamp(6, 20);
    if (tds <= 180) {
      return _TdsDiagnosis(
        level: 'Soft / Natural TDS',
        tech: 'UV + UF + Copper Preservation Recommended',
        summary:
            'Water TDS ($tds ppm) has low dissolved salts. UV+UF sterilizes microbes while keeping healthy minerals intact with zero reject water. Recommended tank for ${_familySize.round()} members: ${minTankLiters}L+.',
        color: AppTheme.successGreen,
      );
    } else if (tds <= 400) {
      return _TdsDiagnosis(
        level: 'Moderate Municipal TDS',
        tech: 'RO + UV + TDS Modulator or NF Balance',
        summary:
            'Moderate mineral range ($tds ppm). Smart RO+UV or Nanofiltration retains calcium & magnesium while filtering chlorine & micro-impurities. Ideal tank for ${_familySize.round()} members: ${minTankLiters}L+.',
        color: AppTheme.aquaPrimary,
      );
    } else if (tds <= 950) {
      return _TdsDiagnosis(
        level: 'Hard / Elevated TDS',
        tech: '8-Stage RO + UV + Alkaline Copper Required',
        summary:
            'High hardness & dissolved solids ($tds ppm). Reverse Osmosis + UV with Alkaline/Copper mineralizer reduces hardness cleanly. Suggested capacity for ${_familySize.round()} members: ${minTankLiters}L+.',
        color: AppTheme.ctaOrange,
      );
    } else {
      return _TdsDiagnosis(
        level: 'Very High / Brackish Borewell TDS',
        tech: 'Heavy-Duty High-Recovery RO + Anti-Scalant Required',
        summary:
            'Extreme brackish TDS ($tds ppm). Needs a high-rejection TFC RO membrane (up to 2500 ppm) with 100 GPD booster pump and anti-scalant protection. Family capacity: ${minTankLiters}L+.',
        color: const Color(0xFF0284C7),
      );
    }
  }

  Widget _buildAnalyzerCard(
    int tdsInt,
    _TdsDiagnosis diagnosis,
    bool isDark,
  ) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.science_rounded, color: AppTheme.aquaPrimary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Water TDS Analyzer',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Visual TDS Arc Gauge
          Center(
            child: SizedBox(
              width: 220,
              height: 126,
              child: CustomPaint(
                painter: _TdsArcGaugePainter(
                  tdsValue: _tdsValue,
                  activeColor: diagnosis.color,
                  isDark: isDark,
                ),
                child: Align(
                  alignment: const Alignment(0, 0.72),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$tdsInt ppm',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: diagnosis.color,
                          height: 1.05,
                        ),
                      ),
                      Text(
                        diagnosis.level,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: diagnosis.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Exact Area TDS (0–2500 ppm)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _tdsTextController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'PPM',
                    isDense: true,
                  ),
                  onChanged: (val) {
                    final parsed = double.tryParse(val);
                    if (parsed != null) {
                      setState(() {
                        _tdsValue = parsed.clamp(0, 2500).toDouble();
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          Slider(
            value: _tdsValue,
            min: 0,
            max: 2500,
            divisions: 50,
            label: '$tdsInt ppm',
            activeColor: diagnosis.color,
            onChanged: _updateTds,
          ),
          const Text(
            'Quick Area Presets',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _PresetChip(
                label: 'Chennai Metro 350 ppm',
                onTap: () => _updateTds(350, source: 'Municipal'),
              ),
              _PresetChip(
                label: 'Borewell Hard Water 950 ppm',
                onTap: () => _updateTds(950, source: 'Borewell'),
              ),
              _PresetChip(
                label: 'River/Tank 180 ppm',
                onTap: () => _updateTds(180, source: 'Mixed'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Water Source',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _sources.map((src) {
              return ChoiceChip(
                label: Text(src),
                selected: _waterSource == src,
                onSelected: (_) => setState(() => _waterSource = src),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.groups_rounded,
                size: 18,
                color: AppTheme.aquaPrimary,
              ),
              const SizedBox(width: 6),
              const Text(
                'Family Size:',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const Spacer(),
              Text(
                '${_familySize.round()} Members',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppTheme.aquaPrimary,
                ),
              ),
            ],
          ),
          Slider(
            value: _familySize,
            min: 1,
            max: 10,
            divisions: 9,
            label: '${_familySize.round()} Members',
            activeColor: AppTheme.aquaPrimary,
            onChanged: (val) => setState(() => _familySize = val),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsColumn(
    int tdsInt,
    _TdsDiagnosis diagnosis,
    List<dynamic> recommendations,
    bool isApprovedDealer,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live AI Purification Diagnosis Banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                diagnosis.color.withValues(alpha: isDark ? 0.25 : 0.14),
                AppTheme.aquaPrimary.withValues(alpha: isDark ? 0.2 : 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: diagnosis.color.withValues(alpha: 0.45),
              width: 1.4,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: diagnosis.color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Purification Diagnosis • $_waterSource ($tdsInt ppm)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: diagnosis.color,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      diagnosis.tech,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      diagnosis.summary,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(
              'Recommended Purifiers (${recommendations.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.brandYellow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Family ${_familySize.round()}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (recommendations.isEmpty)
          const GlassCard(
            child: Text(
              'No exact purifier matches this extreme TDS value. Try adjusting TDS between 50 and 2500 ppm.',
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final crossAxisCount = width >= 760
                  ? 3
                  : width >= 480
                      ? 2
                      : 2;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: width >= 760 ? 16 : 12,
                  mainAxisSpacing: width >= 760 ? 16 : 12,
                  mainAxisExtent: width >= 760 ? 322.0 : 314.0,
                ),
                itemCount: recommendations.length,
                itemBuilder: (context, index) {
                  final product = recommendations[index];
                  return StaggeredItem(
                    index: index,
                    child: ProductCard(
                      product: product,
                      isApprovedDealer: isApprovedDealer,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ProductDetailScreen(product: product),
                        ),
                      ),
                      onAddToCart: () {
                        final qty =
                            context.read<CartProvider>().addProduct(product);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${product.name} added (Qty: $qty)'),
                            backgroundColor: AppTheme.successGreen,
                          ),
                        );
                      },
                    ),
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
    final tdsInt = _tdsValue.round();
    final diagnosis = _diagnose(tdsInt);
    final catalog = context.watch<CatalogProvider>();
    final isApprovedDealer =
        context.watch<AuthProvider>().user?.isApprovedDealer ?? false;
    final recommendations =
        catalog.recommendForTds(tdsInt, waterSource: _waterSource);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = MediaQuery.sizeOf(context).width >= 850;
    final pad = EdgeInsets.all(isDesktop ? 24 : 14);

    final body = SingleChildScrollView(
      padding: pad,
      child: isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: _buildAnalyzerCard(tdsInt, diagnosis, isDark),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 8,
                  child: _buildRecommendationsColumn(
                    tdsInt,
                    diagnosis,
                    recommendations,
                    isApprovedDealer,
                    isDark,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildAnalyzerCard(tdsInt, diagnosis, isDark),
                const SizedBox(height: 16),
                _buildRecommendationsColumn(
                  tdsInt,
                  diagnosis,
                  recommendations,
                  isApprovedDealer,
                  isDark,
                ),
              ],
            ),
    );

    if (widget.asPage) {
      return Scaffold(
        appBar: AppBar(title: const Text('TDS AI Water Recommender')),
        body: body,
      );
    }
    return body;
  }
}

class _TdsArcGaugePainter extends CustomPainter {
  final double tdsValue;
  final Color activeColor;
  final bool isDark;

  _TdsArcGaugePainter({
    required this.tdsValue,
    required this.activeColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 14);
    final radius = math.min(size.width * 0.43, size.height * 0.78);
    final rect = Rect.fromCircle(center: center, radius: radius);

    const startAngle = math.pi;
    const sweepTotal = math.pi;
    final fraction = (tdsValue / 2500).clamp(0.0, 1.0);

    canvas.drawArc(
      rect,
      startAngle,
      sweepTotal,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..color = isDark ? Colors.white12 : const Color(0xFFE2E8F0),
    );

    canvas.drawArc(
      rect,
      startAngle,
      sweepTotal * fraction,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..color = activeColor,
    );
  }

  @override
  bool shouldRepaint(covariant _TdsArcGaugePainter oldDelegate) {
    return oldDelegate.tdsValue != tdsValue ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.isDark != isDark;
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PresetChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(
        label,
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _TdsDiagnosis {
  final String level;
  final String tech;
  final String summary;
  final Color color;

  const _TdsDiagnosis({
    required this.level,
    required this.tech,
    required this.summary,
    required this.color,
  });
}
