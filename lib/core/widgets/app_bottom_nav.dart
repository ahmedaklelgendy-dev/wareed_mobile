import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../constants/app_icons.dart';
import '../theme/app_colors.dart';
import 'app_icon.dart';

enum AppNavDestination { home, requests, notifications, profile }

/// Clean 4-tab bottom navigation bar matching the redesigned home UI:
/// الرئيسية | طلباتي | الإشعارات | حسابي
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.selected,
    required this.onSelected,
    this.unreadNotifications = 0,
  });

  final AppNavDestination selected;
  final ValueChanged<AppNavDestination> onSelected;
  final int unreadNotifications;

  static const _activeColor = Color(0xFFC40F2B);
  static const _inactiveColor = Color(0xFF8C8580);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: Color(0xFFEBE8E4), width: 0.6),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  _item(
                    destination: AppNavDestination.home,
                    label: t.home,
                    icon: AppIcon(
                      selected == AppNavDestination.home
                          ? AppIcons.homeFilled
                          : AppIcons.homeOutline,
                      color: selected == AppNavDestination.home
                          ? _activeColor
                          : _inactiveColor,
                      size: 22,
                    ),
                  ),
                  _item(
                    destination: AppNavDestination.requests,
                    label: t.myRequestsTab,
                    icon: Icon(
                      Icons.format_list_bulleted_rounded,
                      color: selected == AppNavDestination.requests
                          ? _activeColor
                          : _inactiveColor,
                      size: 23,
                    ),
                  ),
                  _item(
                    destination: AppNavDestination.notifications,
                    label: t.notificationsTitle,
                    icon: Badge(
                      isLabelVisible: unreadNotifications > 0,
                      backgroundColor: _activeColor,
                      label: Text('$unreadNotifications'),
                      child: AppIcon(
                        AppIcons.bell,
                        color: selected == AppNavDestination.notifications
                            ? _activeColor
                            : _inactiveColor,
                        size: 22,
                      ),
                    ),
                  ),
                  _item(
                    destination: AppNavDestination.profile,
                    label: t.myAccountTab,
                    icon: AppIcon(
                      selected == AppNavDestination.profile
                          ? AppIcons.userFilled
                          : AppIcons.userOutline,
                      color: selected == AppNavDestination.profile
                          ? _activeColor
                          : _inactiveColor,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item({
    required AppNavDestination destination,
    required String label,
    required Widget icon,
  }) {
    final active = selected == destination;
    return Expanded(
      child: InkWell(
        onTap: () => onSelected(destination),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? _activeColor : _inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
