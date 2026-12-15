import 'package:damy/core/widgets/app_bottom_nav.dart';
import 'package:damy/core/widgets/donor_news_ticker_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/profile/presentation/cubit/profile_cubit.dart';
import '../../l10n/app_localizations.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, required this.location});
  final Widget child;
  final String location;
  static const paths = ['/', '/requests', '/notifications', '/profile'];

  @override
  Widget build(BuildContext context) {
    final index = paths.indexOf(location);
    final onHome = location == '/';
    final unread =
        context.watch<ProfileCubit>().state.profile?.unreadNotifications ?? 0;
    return PopScope(
      canPop: onHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !onHome) context.go('/');
      },
      child: Scaffold(
        body: SafeArea(bottom: false, child: child),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DonorNewsTickerBar(),
            AppBottomNav(
              selected: AppNavDestination.values[index < 0 ? 0 : index],
              onSelected: (destination) => context.go(paths[destination.index]),
              unreadNotifications: unread,
            ),
          ],
        ),
      ),
    );
  }
}

class PendingTabPage extends StatelessWidget {
  const PendingTabPage({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(AppLocalizations.of(context)!.placeholder),
      ],
    ),
  );
}
