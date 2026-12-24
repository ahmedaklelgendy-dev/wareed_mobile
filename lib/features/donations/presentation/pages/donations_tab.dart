import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/widgets/animated_reveal.dart';
import '../../../../core/widgets/feedback_state.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../l10n/app_localizations.dart';
import '../cubit/donations_cubit.dart';
import '../widgets/donation_card.dart';

/// The "Donations" tab on Home: active cases first, finished ones at the end.
class DonationsTab extends StatelessWidget {
  const DonationsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final s = context.watch<DonationsCubit>().state;
    if (s.status == DonationsStatus.loading) {
      return ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const DonationCardSkeleton(),
      );
    }
    if (s.status == DonationsStatus.failure) {
      return ErrorState(
        message: failureMessage(t, s.failure!),
        retryLabel: t.retry,
        onRetry: () => context.read<DonationsCubit>().load(),
      );
    }
    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: () => context.read<DonationsCubit>().load(),
      child: s.items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 120),
                EmptyState(message: t.donationsEmpty),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: s.items.length + (s.nextBefore == null ? 0 : 1),
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                if (i == s.items.length) {
                  return Center(
                    child: TextButton(
                      key: const Key('donations-load-more'),
                      onPressed: s.loadingMore
                          ? null
                          : () => context.read<DonationsCubit>().loadMore(),
                      child: s.loadingMore
                          ? const SizedBox(
                              width: 52,
                              height: 14,
                              child: Shimmer(
                                child: ShimmerBox(height: 14, radius: 7),
                              ),
                            )
                          : Text(
                              s.loadMoreFailure == null ? t.loadMore : t.retry,
                            ),
                    ),
                  );
                }
                return FadeSlideIn(
                  key: ValueKey('donation-slide-${s.items[i].id}'),
                  index: i,
                  child: DonationCard(
                    donation: s.items[i],
                    onTap: () => context.push('/donations/${s.items[i].id}'),
                  ),
                );
              },
            ),
    );
  }
}
