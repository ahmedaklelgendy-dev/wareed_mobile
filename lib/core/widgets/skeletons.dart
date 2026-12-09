import 'package:flutter/material.dart';

import 'shimmer.dart';

/// White card shell shared by all skeleton cards. The shimmer only sweeps the
/// grey placeholder blocks, keeping the card outline calm and readable.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 16,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0xFFEAE6E2), width: 0.7),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.02),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Shimmer(child: child),
  );
}

/// Skeleton that mirrors [CompactRequestCard].
class RequestCardSkeleton extends StatelessWidget {
  const RequestCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ShimmerBox(height: 28, radius: 0),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const ShimmerBox(width: 46, height: 46, radius: 12),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(widthFactor: 0.62, height: 13),
                    SizedBox(height: 8),
                    SkeletonLine(widthFactor: 0.42, height: 10),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ShimmerBox(width: 78, height: 38, radius: 11),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Skeleton that mirrors [UrgentRequestCard] (used in the horizontal carousel).
class UrgentRequestCardSkeleton extends StatelessWidget {
  const UrgentRequestCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonCard(
    padding: EdgeInsets.zero,
    radius: 16,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ShimmerBox(height: 38, radius: 0),
        Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Row(
                children: [
                  ShimmerBox(width: 52, height: 52, radius: 14),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonLine(widthFactor: 0.7, height: 14),
                        SizedBox(height: 8),
                        SkeletonLine(widthFactor: 0.5, height: 10),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14),
              SkeletonLine(widthFactor: 0.9, height: 10),
              SizedBox(height: 12),
              ShimmerBox(height: 8, radius: 4),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: ShimmerBox(height: 44, radius: 12)),
                  SizedBox(width: 10),
                  Expanded(child: ShimmerBox(height: 44, radius: 12)),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Skeleton that mirrors [CommunityPostCard].
class PostCardSkeleton extends StatelessWidget {
  const PostCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonCard(
    radius: 18,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Row(
          children: [
            SkeletonCircle(size: 32),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonLine(widthFactor: 0.35, height: 12),
                  SizedBox(height: 6),
                  SkeletonLine(widthFactor: 0.22, height: 9),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        SkeletonLine(widthFactor: 1, height: 11),
        SizedBox(height: 6),
        SkeletonLine(widthFactor: 0.92, height: 11),
        SizedBox(height: 6),
        SkeletonLine(widthFactor: 0.55, height: 11),
        SizedBox(height: 14),
        Row(
          children: [
            ShimmerBox(width: 64, height: 28, radius: 999),
            SizedBox(width: 8),
            ShimmerBox(width: 64, height: 28, radius: 999),
          ],
        ),
      ],
    ),
  );
}

/// Skeleton that mirrors [DonationCard].
class DonationCardSkeleton extends StatelessWidget {
  const DonationCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ShimmerBox(height: 150, radius: 0),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              SkeletonLine(widthFactor: 0.7, height: 15),
              SizedBox(height: 8),
              SkeletonLine(widthFactor: 0.45, height: 11),
              SizedBox(height: 14),
              SkeletonLine(widthFactor: 0.9, height: 9),
              SizedBox(height: 10),
              SkeletonLine(widthFactor: 0.5, height: 12),
              SizedBox(height: 6),
              SkeletonLine(widthFactor: 0.35, height: 9),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Skeleton row for hospitals (page list and directory sheet).
class HospitalRowSkeleton extends StatelessWidget {
  const HospitalRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonCard(
    child: Row(
      children: const [
        ShimmerBox(width: 46, height: 46, radius: 12),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonLine(widthFactor: 0.7, height: 13),
              SizedBox(height: 7),
              SkeletonLine(widthFactor: 0.4, height: 10),
              SizedBox(height: 9),
              ShimmerBox(width: 82, height: 20, radius: 999),
            ],
          ),
        ),
        SizedBox(width: 8),
        SkeletonCircle(size: 40),
      ],
    ),
  );
}

/// Skeleton card for a notification tile.
class NotificationCardSkeleton extends StatelessWidget {
  const NotificationCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonCard(
    radius: 16,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        ShimmerBox(width: 40, height: 40, radius: 12),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonLine(widthFactor: 0.6, height: 12),
              SizedBox(height: 8),
              SkeletonLine(widthFactor: 0.95, height: 10),
              SizedBox(height: 5),
              SkeletonLine(widthFactor: 0.75, height: 10),
              SizedBox(height: 10),
              SkeletonLine(widthFactor: 0.3, height: 8),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Skeleton card for "my donations" pledge rows.
class PledgeCardSkeleton extends StatelessWidget {
  const PledgeCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SkeletonCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Row(
          children: [
            ShimmerBox(width: 46, height: 50, radius: 12),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonLine(widthFactor: 0.65, height: 13),
                  SizedBox(height: 8),
                  SkeletonLine(widthFactor: 0.45, height: 10),
                ],
              ),
            ),
            ShimmerBox(width: 74, height: 32, radius: 10),
          ],
        ),
        SizedBox(height: 14),
        SkeletonLine(widthFactor: 0.55, height: 10),
      ],
    ),
  );
}

/// Profile screen skeleton: identity card plus the setting sections.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    children: const [
      SkeletonLine(widthFactor: 0.35, height: 20),
      SizedBox(height: 8),
      SkeletonLine(widthFactor: 0.55, height: 10),
      SizedBox(height: 18),
      SkeletonCard(
        child: Row(
          children: [
            ShimmerBox(width: 44, height: 44, radius: 14),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonLine(widthFactor: 0.45, height: 14),
                  SizedBox(height: 7),
                  SkeletonLine(widthFactor: 0.3, height: 9),
                ],
              ),
            ),
            ShimmerBox(width: 48, height: 30, radius: 12),
          ],
        ),
      ),
      SizedBox(height: 16),
      SkeletonCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonLine(widthFactor: 0.3, height: 12),
            SizedBox(height: 14),
            SkeletonLine(widthFactor: 0.85, height: 11),
            SizedBox(height: 8),
            SkeletonLine(widthFactor: 0.6, height: 11),
            SizedBox(height: 14),
            SkeletonLine(widthFactor: 0.3, height: 12),
            SizedBox(height: 14),
            SkeletonLine(widthFactor: 0.75, height: 11),
            SizedBox(height: 8),
            SkeletonLine(widthFactor: 0.5, height: 11),
          ],
        ),
      ),
      SizedBox(height: 16),
      SkeletonCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonLine(widthFactor: 0.4, height: 12),
            SizedBox(height: 16),
            SkeletonLine(widthFactor: 0.8, height: 11),
            SizedBox(height: 14),
            SkeletonLine(widthFactor: 0.8, height: 11),
            SizedBox(height: 14),
            SkeletonLine(widthFactor: 0.8, height: 11),
          ],
        ),
      ),
    ],
  );
}

/// Article/policy text skeleton.
class ArticleSkeleton extends StatelessWidget {
  const ArticleSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Shimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonLine(widthFactor: 0.5, height: 16),
            SizedBox(height: 14),
            SkeletonLine(widthFactor: 1, height: 11),
            SizedBox(height: 7),
            SkeletonLine(widthFactor: 0.95, height: 11),
            SizedBox(height: 7),
            SkeletonLine(widthFactor: 0.88, height: 11),
            SizedBox(height: 7),
            SkeletonLine(widthFactor: 0.6, height: 11),
            SizedBox(height: 22),
            SkeletonLine(widthFactor: 0.42, height: 14),
            SizedBox(height: 12),
            SkeletonLine(widthFactor: 1, height: 11),
            SizedBox(height: 7),
            SkeletonLine(widthFactor: 0.92, height: 11),
            SizedBox(height: 7),
            SkeletonLine(widthFactor: 0.7, height: 11),
          ],
        ),
      ),
    ],
  );
}

/// Request details page skeleton.
class RequestDetailsSkeleton extends StatelessWidget {
  const RequestDetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: const [
      SkeletonCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ShimmerBox(width: 52, height: 52, radius: 14),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonLine(widthFactor: 0.55, height: 14),
                      SizedBox(height: 8),
                      SkeletonLine(widthFactor: 0.35, height: 10),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 18),
            SkeletonLine(widthFactor: 0.8, height: 11),
            SizedBox(height: 8),
            SkeletonLine(widthFactor: 0.55, height: 11),
            SizedBox(height: 18),
            ShimmerBox(height: 40, radius: 10),
          ],
        ),
      ),
      SizedBox(height: 14),
      SkeletonCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonLine(widthFactor: 0.4, height: 12),
            SizedBox(height: 14),
            SkeletonLine(widthFactor: 0.9, height: 10),
            SizedBox(height: 8),
            SkeletonLine(widthFactor: 0.7, height: 10),
            SizedBox(height: 8),
            SkeletonLine(widthFactor: 0.5, height: 10),
          ],
        ),
      ),
    ],
  );
}

/// Donation details page skeleton.
class DonationDetailsSkeleton extends StatelessWidget {
  const DonationDetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: 24),
    children: const [
      ShimmerBox(height: 210, radius: 0),
      Padding(
        padding: EdgeInsets.all(16),
        child: Shimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonLine(widthFactor: 0.7, height: 18),
              SizedBox(height: 10),
              SkeletonLine(widthFactor: 0.45, height: 11),
              SizedBox(height: 20),
              SkeletonLine(widthFactor: 0.95, height: 9),
              SizedBox(height: 10),
              SkeletonLine(widthFactor: 0.5, height: 12),
              SizedBox(height: 24),
              SkeletonLine(widthFactor: 0.4, height: 12),
              SizedBox(height: 14),
              ShimmerBox(height: 74, radius: 14),
              SizedBox(height: 22),
              SkeletonLine(widthFactor: 0.3, height: 12),
              SizedBox(height: 10),
              SkeletonLine(widthFactor: 1, height: 10),
              SizedBox(height: 7),
              SkeletonLine(widthFactor: 0.9, height: 10),
              SizedBox(height: 7),
              SkeletonLine(widthFactor: 0.6, height: 10),
            ],
          ),
        ),
      ),
    ],
  );
}

/// 3 stacked request skeletons used while the home feed loads.
class HomeFeedSkeleton extends StatelessWidget {
  const HomeFeedSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      RequestCardSkeleton(),
      SizedBox(height: 12),
      RequestCardSkeleton(),
      SizedBox(height: 12),
      RequestCardSkeleton(),
    ],
  );
}

/// Simple vertical list of skeletons, used inside tabs and bottom sheets.
class SkeletonColumn extends StatelessWidget {
  const SkeletonColumn({
    super.key,
    this.count = 4,
    this.spacing = 10,
    this.itemBuilder,
  });

  final int count;
  final double spacing;
  final Widget Function(int index)? itemBuilder;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < count; i++) ...[
        if (i > 0) SizedBox(height: spacing),
        (itemBuilder ?? (_) => const RequestCardSkeleton())(i),
      ],
    ],
  );
}
