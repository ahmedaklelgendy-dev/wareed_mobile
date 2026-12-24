import 'package:flutter/material.dart';

import '../constants/app_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'app_icon.dart';

class PreviewCard extends StatelessWidget {
  const PreviewCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(AppRadii.card),
      boxShadow: [
        BoxShadow(
          color: AppColors.ink.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Material(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class PreviewPage extends StatelessWidget {
  const PreviewPage({
    super.key,
    required this.title,
    this.subtitle = '',
    required this.children,
    this.onRefresh,
  });
  final String title, subtitle;
  final List<Widget> children;

  /// When set, the page supports pull-to-refresh.
  final Future<void> Function()? onRefresh;
  @override
  Widget build(BuildContext context) {
    final list = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(title, style: AppTextStyles.title), 
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.6),
            ),
          ],
          const SizedBox(height: 14),
          ...children,
        ],
      );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 512),
        child: onRefresh == null
            ? list
            : RefreshIndicator(
                color: AppColors.red,
                onRefresh: onRefresh!,
                child: list,
              ),
      ),
    );
  }
}

class PreviewRow extends StatelessWidget {
  const PreviewRow({
    super.key,
    required this.label,
    required this.icon,
    this.value,
    this.onTap,
    this.trailing,
  });
  final String label, icon;
  final String? value;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: (icon == AppIcons.bloodDropFilled || icon == AppIcons.bloodDropOutline)
        ? ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/branding/app_icon.png',
              width: 34,
              height: 34,
              fit: BoxFit.cover,
            ),
          )
        : Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.subtle, borderRadius: BorderRadius.circular(10)),
            child: AppIcon(icon, color: AppColors.ink, size: 18),
          ),
    title: Text(
      label,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    ),
    subtitle: value == null
        ? null
        : Text(
            value!,
            textDirection: RegExp(r'^[+0-9A-Za-z]').hasMatch(value!)
                ? TextDirection.ltr
                : Directionality.of(context),
            textAlign: Directionality.of(context) == TextDirection.rtl
                ? TextAlign.right
                : TextAlign.left,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
    trailing:
        trailing ??
        (onTap == null
            ? null
            : Transform.flip(
                flipX: Directionality.of(context) == TextDirection.rtl,
                child: const AppIcon(
                  AppIcons.arrowBackRtl,
                  color: AppColors.muted,
                  size: 17,
                ),
              )),
    onTap: onTap,
  );
}

Future<void> showPreviewMessage(
  BuildContext context,
  String title,
  String message,
) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  backgroundColor: Colors.white,
  showDragHandle: true,
  builder: (context) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(
              fontSize: 14,
              height: 1.9,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    ),
  ),
);
