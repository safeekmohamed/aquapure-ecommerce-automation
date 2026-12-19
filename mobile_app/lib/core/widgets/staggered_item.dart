import 'package:flutter/material.dart';

/// Smooth staggered fade + upward slide entrance animation for list and grid items.
class StaggeredItem extends StatefulWidget {
  final int index;
  final Widget child;
  final Duration duration;
  final double offsetY;

  const StaggeredItem({
    super.key,
    required this.index,
    required this.child,
    this.duration = const Duration(milliseconds: 420),
    this.offsetY = 24,
  });

  @override
  State<StaggeredItem> createState() => _StaggeredItemState();
}

class _StaggeredItemState extends State<StaggeredItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curved;
    _slide = Tween<Offset>(
      begin: Offset(0, widget.offsetY / 100),
      end: Offset.zero,
    ).animate(curved);

    final delayMs = (widget.index.clamp(0, 10)) * 45;
    Future<void>.delayed(Duration(milliseconds: delayMs), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}
