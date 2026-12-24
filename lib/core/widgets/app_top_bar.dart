import 'package:flutter/material.dart';

import '../constants/app_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'app_icon.dart';

/// The one back button for the whole app: same icon, size and tap target
/// everywhere (app bars, custom headers, sheets that navigate back).
/// [color] only changes for dark/image backgrounds; default is ink.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed, this.color});

  /// Defaults to popping the current route.
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      icon: Transform.flip(
        flipX: Directionality.of(context) == TextDirection.ltr,
        child: AppIcon(
          AppIcons.arrowBackRtl,
          color: color ?? AppColors.ink,
          size: 20,
        ),
      ),
    );
  }
}

/// The one app bar for every screen: same height, background, title style
/// and back button everywhere. Screens pass only their title, actions and
/// (when needed) a bottom tab bar; styling lives here, not per screen.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.forceBackButton = false,
    this.onBack,
    this.backgroundColor,
  });

  final String? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  /// Overrides the standard back button when a screen truly needs its own.
  final Widget? leading;
  final bool automaticallyImplyLeading;

  /// Always show the back button, even when the route cannot pop
  /// (paired with [onBack] deciding where it goes).
  final bool forceBackButton;
  final VoidCallback? onBack;

  /// Only for screens that genuinely need a different bar background
  /// (e.g. transparent over a hero image). Null = app background.
  final Color? backgroundColor;

  static const double height = 52;

  @override
  Size get preferredSize => Size.fromHeight(height + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final showBack =
        leading == null &&
        automaticallyImplyLeading &&
        (forceBackButton || canPop);
    return AppBar(
      backgroundColor: backgroundColor ?? AppColors.background,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: height,
      centerTitle: false,
      // Title sits next to the back button, or 16 from the edge without one.
      titleSpacing: (leading != null || showBack) ? 0 : 16,
      automaticallyImplyLeading: false,
      leading:
          leading ??
          (showBack ? AppBackButton(onPressed: onBack) : null),
      title: title == null
          ? null
          : Text(
              title!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.title,
            ),
      actions: actions,
      bottom: bottom,
    );
  }
}
