import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/widgets/animated_reveal.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home_feed/presentation/cubit/feed_cubit.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../cubit/notifications_cubit.dart';

class NotificationsPageView extends StatefulWidget {
  const NotificationsPageView({super.key});
  @override
  State<NotificationsPageView> createState() => _NotificationsPageViewState();
}

class _NotificationsPageViewState extends State<NotificationsPageView> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationsCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final s = context.watch<NotificationsCubit>().state;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: context.canPop() ? const BackButton() : null,
        title: Text(
          t.notificationsTitle,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        actions: [
          if (s.unreadCount > 0)
            TextButton(
              key: const Key('mark-all-read'),
              onPressed: () async {
                await context.read<NotificationsCubit>().markAllRead();
                if (context.mounted) {
                  context.read<FeedCubit>().load();
                  context.read<ProfileCubit>().load();
                }
              },
              child: Text(
                t.markAllRead,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 512),
          child: s.loading
              ? ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  itemCount: 5,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, _) => const NotificationCardSkeleton(),
                )
              : s.failure != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(failureMessage(t, s.failure!)),
                    TextButton(
                      onPressed: () =>
                          context.read<NotificationsCubit>().load(),
                      child: Text(t.retry),
                    ),
                  ],
                )
              : s.items.isEmpty
              ? RefreshIndicator(
                  onRefresh: () => context.read<NotificationsCubit>().load(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 180),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppColors.red.withValues(alpha: 0.06),
                        shape: BoxShape.circle,
                      ),
                      child: const AppIcon(
                        AppIcons.bell,
                        size: 32,
                        color: AppColors.red,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                          t.notificationsEmpty,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                        ],
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => context.read<NotificationsCubit>().load(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    children: [
                      for (final n in s.items)
                        FadeSlideIn(
                          key: ValueKey('notification-slide-${n.id}'),
                          index: s.items.indexOf(n),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Material(
                              color: n.read
                                  ? Colors.white
                                  : const Color(0xFFFFF7F6),
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                key: Key('notification-${n.id}'),
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  context.read<NotificationsCubit>().markRead(
                                    n,
                                  );
                                  context.read<FeedCubit>().load();
                                  context.read<ProfileCubit>().load();
                                  final postId = n.postId;
                                  final hasPostId =
                                      postId != null && postId > 0;
                                  switch (n.type) {
                                    case 'new_donation':
                                      if (hasPostId) {
                                        context.push('/donations/$postId');
                                      } else {
                                        context.push('/donations');
                                      }
                                    case 'contact_reply':
                                      context.push('/contact');
                                    case 'new_request':
                                      if (hasPostId) {
                                        context.push(
                                          '/request-details/$postId',
                                        );
                                      } else {
                                        context.go('/');
                                      }
                                    case 'pledge':
                                    case 'pledge_update':
                                    case 'request_status':
                                    case 'request_fulfilled':
                                    case 'request_cancelled':
                                      if (hasPostId) {
                                        context.push(
                                          '/request-details/$postId',
                                        );
                                      } else {
                                        context.go('/requests');
                                      }
                                    default:
                                      context.go('/requests');
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: n.read
                                          ? AppColors.ink.withValues(
                                              alpha: 0.07,
                                            )
                                          : AppColors.red.withValues(
                                              alpha: 0.12,
                                            ),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      n.type == 'new_request' ||
                                              n.type == 'new_donation'
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: Image.asset(
                                                'assets/branding/app_icon.png',
                                                width: 40,
                                                height: 40,
                                                fit: BoxFit.cover,
                                              ),
                                            )
                                          : Container(
                                              width: 40,
                                              height: 40,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: n.read
                                                    ? const Color(0xFFF5F5F5)
                                                    : AppColors.red.withValues(
                                                        alpha: 0.08,
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: AppIcon(
                                                n.type == 'pledge'
                                                    ? AppIcons.userOutline
                                                    : n.type ==
                                                              'pledge_update' ||
                                                          n.type ==
                                                              'request_status'
                                                    ? AppIcons.check
                                                    : AppIcons.bell,
                                                size: 21,
                                                color: n.read
                                                    ? AppColors.muted
                                                    : AppColors.red,
                                              ),
                                            ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    n.title,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      height: 1.5,
                                                      fontWeight: n.read
                                                          ? FontWeight.w600
                                                          : FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                                if (!n.read) ...[
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    width: 7,
                                                    height: 7,
                                                    decoration:
                                                        const BoxDecoration(
                                                          color: AppColors.red,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              n.body,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                height: 1.7,
                                                color: AppColors.muted,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              children: [
                                                const AppIcon(
                                                  AppIcons.clock,
                                                  size: 12,
                                                  color: AppColors.muted,
                                                ),
                                                const SizedBox(width: 5),
                                                Flexible(
                                                  child: Text(
                                                    DateFormat(
                                                      'd MMM · h:mm a',
                                                      Localizations.localeOf(
                                                        context,
                                                      ).toString(),
                                                    ).format(
                                                      n.createdAt.toLocal(),
                                                    ),
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      color: AppColors.muted,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (s.hasMore)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              if (s.moreFailure != null)
                                Text(
                                  failureMessage(t, s.moreFailure!),
                                  textAlign: TextAlign.center,
                                ),
                              TextButton(
                                key: const Key('notifications-load-more'),
                                onPressed: s.loadingMore
                                    ? null
                                    : () => context
                                          .read<NotificationsCubit>()
                                          .loadMore(),
                                child: s.loadingMore
                                    ? const SizedBox(
                                        width: 52,
                                        height: 14,
                                        child: Shimmer(
                                          child: ShimmerBox(
                                            height: 14,
                                            radius: 7,
                                          ),
                                        ),
                                      )
                                    : Text(
                                        s.moreFailure == null
                                            ? t.loadMore
                                            : t.retry,
                                      ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
