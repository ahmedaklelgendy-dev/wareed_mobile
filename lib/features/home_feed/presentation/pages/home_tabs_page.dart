import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/feature_flags.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../donations/presentation/cubit/donations_cubit.dart';
import '../../../donations/presentation/pages/donations_tab.dart';
import '../../../home_feed/presentation/cubit/feed_cubit.dart';
import 'home_feed_page.dart';

/// Home with two tabs: blood requests (the existing feed) and donations.
class HomeTabsPage extends StatefulWidget {
  const HomeTabsPage({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<HomeTabsPage> createState() => _HomeTabsPageState();
}

class _HomeTabsPageState extends State<HomeTabsPage> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final unread =
        context.watch<FeedCubit>().state.home?.unreadNotifications ?? 0;

    if (!FeatureFlags.kEnableDonations) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 512),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    Tooltip(
                      message: t.notificationsTitle,
                      child: IconButton(
                        constraints: const BoxConstraints.tightFor(
                          width: 40,
                          height: 40,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => context.push('/notifications'),
                        icon: Badge(
                          key: const Key('bell-badge'),
                          isLabelVisible: unread > 0,
                          label: Text('$unread'),
                          child: const AppIcon(
                            AppIcons.bell,
                            color: AppColors.ink,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              const Expanded(
                child: HomeFeedPage(),
              ),
            ],
          ),
        ),
      );
    } else {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 512),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 16, 0),
                child: Row(
                  children: [
                    // جرس الإشعارات على الشمال
                    Tooltip(
                      message: t.notificationsTitle,
                      child: IconButton(
                        constraints: const BoxConstraints.tightFor(
                          width: 40,
                          height: 40,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => context.push('/notifications'),
                        icon: Badge(
                          key: const Key('bell-badge'),
                          isLabelVisible: unread > 0,
                          label: Text('$unread'),
                          child: const AppIcon(
                            AppIcons.bell,
                            color: AppColors.ink,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    // الـ SegmentedButton في الوسط ممتد
                    Expanded(
                      child: Center(
                        child: SegmentedButton<int>(
                          key: const Key('home-tabs'),
                          showSelectedIcon: false,
                          style: SegmentedButton.styleFrom(
                            selectedBackgroundColor: AppColors.ink,
                            selectedForegroundColor: Colors.white,
                          ),
                          segments: [
                            ButtonSegment(
                              value: 0,
                              label: Text(t.bloodRequestsTab),
                            ),
                            ButtonSegment(
                              value: 1,
                              label: Text(t.donationsTab),
                            ),
                          ],
                          selected: {_tab},
                          onSelectionChanged: (s) =>
                              setState(() => _tab = s.first),
                        ),
                      ),
                    ),
                    // مساحة موازية للجرس على اليمين لتوسيط الـ SegmentedButton
                    const SizedBox(width: 40),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    const HomeFeedPage(),
                    BlocProvider(
                      create: (_) => getIt<DonationsCubit>()..load(),
                      child: const DonationsTab(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}
