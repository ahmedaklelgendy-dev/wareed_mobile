import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Wareed's loader: a heartbeat (ECG) line that draws itself, then erases.
///
/// Use [AppLoader.centered] for full-screen/section loading, and a small
/// white [AppLoader] inside red buttons.
class AppLoader extends StatefulWidget {
  const AppLoader({
    super.key,
    this.size = 44,
    this.color = AppColors.red,
    this.label,
  });

  static Widget centered({double size = 44, String? label}) =>
      Center(child: AppLoader(size: size, label: label));

  final double size;
  final Color color;
  final String? label;

  @override
  State<AppLoader> createState() => _AppLoaderState();
}

class _AppLoaderState extends State<AppLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.size * 1.8;
    final height = widget.size * 0.9;
    final line = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        size: Size(width, height),
        painter: _HeartbeatPainter(
          color: widget.color,
          progress: Curves.easeInOut.transform(_controller.value),
          strokeWidth: math.max(2.0, widget.size / 11),
        ),
      ),
    );
    final loader = widget.label == null
        ? line
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              line,
              const SizedBox(height: 14),
              Text(
                widget.label!,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ],
          );
    return Semantics(
      label: widget.label ?? 'Loading',
      child: loader,
    );
  }
}

class _HeartbeatPainter extends CustomPainter {
  const _HeartbeatPainter({
    required this.color,
    required this.progress,
    required this.strokeWidth,
  });

  final Color color;

  /// 0..1 across one cycle: the line draws in, then erases behind itself.
  final double progress;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final mid = h / 2;
    // ECG polyline: flat, small rise, tall spike, deep dip, flat again.
    final path = Path()
      ..moveTo(w * 0.03, mid)
      ..lineTo(w * 0.28, mid)
      ..lineTo(w * 0.37, h * 0.23)
      ..lineTo(w * 0.48, h * 0.80)
      ..lineTo(w * 0.57, mid)
      ..lineTo(w * 0.97, mid);
    final metric = path.computeMetrics().first;
    final length = metric.length;
    // First 55% of the cycle draws the line in; the rest erases it from
    // the tail, like a heart monitor trace sweeping across.
    final double start;
    final double end;
    if (progress < 0.55) {
      start = 0;
      end = length * (progress / 0.55);
    } else {
      start = length * ((progress - 0.55) / 0.45);
      end = length;
    }
    if (end <= start) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(metric.extractPath(start, end), paint);
    // Glowing dot at the drawing head.
    final head = metric.getTangentForOffset(end)?.position;
    if (head != null && progress < 0.55) {
      canvas.drawCircle(head, strokeWidth * 0.9, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_HeartbeatPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth;
}
