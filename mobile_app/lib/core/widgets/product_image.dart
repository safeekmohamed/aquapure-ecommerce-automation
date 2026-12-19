import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Displays real commercial product photography from `imageUrl` on a pure white
/// studio background using `BoxFit.contain`, with a clean loading indicator
/// and fallback icon.
class ProductImage extends StatelessWidget {
  final String imageUrl;
  final String category;
  final String productName;
  final String productId;
  final String heroTag;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry padding;

  const ProductImage({
    super.key,
    required this.imageUrl,
    required this.category,
    this.productName = '',
    this.productId = '',
    required this.heroTag,
    this.fit = BoxFit.contain,
    this.borderRadius,
    this.padding = const EdgeInsets.all(8),
  });

  static Widget _errorFallback() {
    return const Center(
      child: Icon(
        Icons.water_drop,
        size: 48,
        color: AppTheme.aquaPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(10);
    final url = imageUrl.trim();

    final content = ClipRRect(
      borderRadius: radius,
      child: Container(
        color: Colors.white,
        padding: padding,
        child: url.isEmpty
            ? _errorFallback()
            : Image.network(
                url,
                fit: fit,
                width: double.infinity,
                height: double.infinity,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppTheme.aquaPrimary,
                      ),
                    ),
                  );
                },
                errorBuilder: (_, __, ___) => _errorFallback(),
              ),
      ),
    );

    if (heroTag.isEmpty) return content;
    return Hero(tag: heroTag, child: content);
  }
}
