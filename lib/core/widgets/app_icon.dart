import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/app_icons.dart';

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.asset, {
    super.key,
    required this.color,
    this.size = 24,
    this.semanticLabel,
  });
  final String asset;
  final Color color;
  final double size;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) {
    if (asset == AppIcons.bloodDropFilled ||
        asset == AppIcons.bloodDropOutline) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.25),
        child: Image.asset(
          'assets/branding/app_icon.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          semanticLabel: semanticLabel,
        ),
      );
    }
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      semanticsLabel: semanticLabel,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
