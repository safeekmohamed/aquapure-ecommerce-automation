import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import '../theme/app_theme.dart';

/// Fullscreen Pinch-to-Zoom lightbox powered by `photo_view` (`PhotoView.customChild`)
/// showing the product photograph on a pure white studio background.
class PinchZoomLightbox extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String category;
  final String heroTag;

  const PinchZoomLightbox({
    super.key,
    required this.imageUrl,
    required this.title,
    required this.category,
    required this.heroTag,
  });

  static Future<void> open(
    BuildContext context, {
    required String imageUrl,
    required String title,
    required String category,
    required String heroTag,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.94),
        pageBuilder: (context, animation, secondaryAnimation) {
          return FadeTransition(
            opacity: animation,
            child: PinchZoomLightbox(
              imageUrl: imageUrl,
              title: title,
              category: category,
              heroTag: heroTag,
            ),
          );
        },
      ),
    );
  }

  Widget _buildContent() {
    final url = imageUrl.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(20),
        child: url.isEmpty
            ? const Center(
                child: Icon(
                  Icons.water_drop,
                  size: 64,
                  color: AppTheme.aquaPrimary,
                ),
              )
            : Image.network(
                url,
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
                    size: 64,
                    color: AppTheme.aquaPrimary,
                  ),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.65),
        foregroundColor: Colors.white,
        title: Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Stack(
        children: [
          PhotoView.customChild(
            heroAttributes: PhotoViewHeroAttributes(tag: heroTag),
            minScale: PhotoViewComputedScale.contained,
            initialScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 3.5,
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            childSize: Size(size.width * 0.88, size.height * 0.72),
            child: _buildContent(),
          ),
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Text(
                  'Pinch or double-tap to zoom • Drag to pan',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
