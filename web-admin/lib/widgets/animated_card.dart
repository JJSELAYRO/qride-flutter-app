import 'package:flutter/material.dart';

/// 🎨 Animated Card Widget with Hover Effects
/// Features:
/// - Smooth hover animations
/// - Scale and elevation transitions
/// - Configurable animation duration
/// - Beautiful shadow effects
class AnimatedCard extends StatefulWidget {
  final Widget child;
  final Duration animationDuration;
  final double hoverScale;
  final double baseElevation;
  final double hoverElevation;
  final EdgeInsets margin;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  const AnimatedCard({
    super.key,
    required this.child,
    this.animationDuration = const Duration(milliseconds: 200),
    this.hoverScale = 1.02,
    this.baseElevation = 4,
    this.hoverElevation = 12,
    this.margin = EdgeInsets.zero,
    this.borderRadius,
    this.onTap,
  });

  @override
  State<AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<AnimatedCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _elevationAnimation;


  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.hoverScale,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    _elevationAnimation = Tween<double>(
      begin: widget.baseElevation,
      end: widget.hoverElevation,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onHover(bool isHovered) {
    if (isHovered) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: widget.margin,
      child: MouseRegion(
        onEnter: (_) => _onHover(true),
        onExit: (_) => _onHover(false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.scale(
                scale: _scaleAnimation.value,
                child: Material(
                  elevation: _elevationAnimation.value,
                  borderRadius: widget.borderRadius ??
                      BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: widget.borderRadius ??
                          BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: _elevationAnimation.value,
                          offset: Offset(0, _elevationAnimation.value / 2),
                        ),
                      ],
                    ),
                    child: widget.child,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}