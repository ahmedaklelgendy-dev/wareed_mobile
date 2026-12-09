import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A lightweight shimmer effect: sweeps a soft highlight across whatever the
/// child paints. Wrap skeleton placeholders with [ShimmerLoading].
///
/// No external package is required. When the platform asks for reduced motion
/// the child is shown as-is (a calm static placeholder).
class Shimmer extends StatefulWidget {
  const Shimmer({
    super.key,
    required this.child,
    this.baseColor = AppColors.shimmerBase,
    this.highlightColor = AppColors.shimmerHighlight,
    this.period = const Duration(milliseconds: 1350),
  });

  final Widget child;
  final Color baseColor;
  final Color highlightColor;
  final Duration period;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant Shimmer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) {
      _controller.duration = widget.period;
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) return widget.child;

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        // -1.6 .. 1.6: the gradient band starts off-screen and sweeps across.
        final shift = (_controller.value * 2 - 1) * 1.6;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            colors: [widget.baseColor, widget.highlightColor, widget.baseColor],
            stops: const [0.2, 0.5, 0.8],
            begin: Alignment(-1 + shift, -0.45),
            end: Alignment(1 + shift, 0.45),
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

/// Convenience wrapper used by every skeleton screen.
class ShimmerLoading extends StatelessWidget {
  const ShimmerLoading({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Shimmer(child: child);
}

/// A rounded block used to compose skeletons. It is intentionally static: the
/// [ShimmerLoading] parent animates the sweep across all blocks at once.
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height,
    this.radius = 8,
    this.shape = BoxShape.rectangle,
    this.color = AppColors.shimmerBase,
  });

  final double? width;
  final double? height;
  final double radius;
  final BoxShape shape;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      shape: shape,
      borderRadius: shape == BoxShape.circle
          ? null
          : BorderRadius.circular(radius),
    ),
  );
}

/// A skeleton text line. [widthFactor] is relative to the available width.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({super.key, this.widthFactor = 1, this.height = 11});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: widthFactor,
    child: ShimmerBox(height: height, radius: height / 2),
  );
}

/// Circle placeholder (avatars, icon badges, dots).
class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({
    super.key,
    required this.size,
    this.color = AppColors.shimmerBase,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ShimmerBox(
    width: size,
    height: size,
    shape: BoxShape.circle,
    color: color,
  );
}
