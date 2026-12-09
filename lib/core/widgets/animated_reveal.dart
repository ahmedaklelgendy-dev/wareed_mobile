import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_motion.dart';

/// Fades and slides [child] into place. [index] staggers list items so a freshly
/// loaded screen reveals its data in a natural cascade instead of popping in.
///
/// The animation runs once per widget state, so scroll rebuilds do not replay
/// it. Reduced-motion settings show the child immediately.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = AppMotion.slow,
    this.delay = AppMotion.stagger,
    this.slideOffset = const Offset(0, 18),
    this.curve = AppMotion.enter,
    this.animate = true,
  });

  final Widget child;
  final int index;
  final Duration duration;
  final Duration delay;
  final Offset slideOffset;
  final Curve curve;
  final bool animate;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  Timer? _timer;
  bool _scheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scheduled) return;
    _scheduled = true;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!widget.animate || reduceMotion) {
      _controller.value = 1;
      return;
    }
    final wait = widget.delay * widget.index.clamp(0, 12);
    if (wait == Duration.zero) {
      _controller.forward();
    } else {
      _timer = Timer(wait, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final t = widget.curve.transform(_controller.value);
      return Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(
            widget.slideOffset.dx * (1 - t),
            widget.slideOffset.dy * (1 - t),
          ),
          child: child,
        ),
      );
    },
  );
}

/// Smoothly swaps between loading / error / data bodies while keeping the
/// surrounding layout stable. Give each child a different key.
class AnimatedContentSwap extends StatelessWidget {
  const AnimatedContentSwap({
    super.key,
    required this.child,
    this.duration = AppMotion.normal,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final Duration duration;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: duration,
    switchInCurve: AppMotion.enter,
    switchOutCurve: Curves.easeIn,
    layoutBuilder: (currentChild, previousChildren) => Stack(
      alignment: alignment,
      children: [...previousChildren, ?currentChild],
    ),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.02),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    child: child,
  );
}
