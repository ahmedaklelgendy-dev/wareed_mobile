import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/donation_case.dart';

/// Image with a quiet placeholder when there is no image or it fails to load.
class DonationImage extends StatelessWidget {
  const DonationImage({super.key, required this.url, this.height = 150});
  final String? url;
  final double height;
  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      width: double.infinity,
      color: AppColors.subtle,
      alignment: Alignment.center,
      child: const Icon(Icons.favorite_border, color: AppColors.muted),
    );
    if (url == null) return placeholder;
    return Image.network(
      url!,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : Shimmer(
              child: ShimmerBox(
                width: double.infinity,
                height: height,
                radius: 0,
              ),
            ),
    );
  }
}

class DonationProgress extends StatelessWidget {
  const DonationProgress({super.key, required this.donation});
  final DonationCase donation;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            key: const Key('donation-progress'),
            value: donation.progress,
            minHeight: 9,
            backgroundColor: AppColors.subtle,
            color: donation.isCompleted ? AppColors.success : AppColors.red,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          t.donationRaised(
            _money(donation.collectedAmount),
            _money(donation.goalAmount),
          ),
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        Text(
          t.donationDonorsCount(donation.donorsCount),
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );
  }
}

String _money(int value) {
  final digits = value.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

class DonationCard extends StatelessWidget {
  const DonationCard({super.key, required this.donation, required this.onTap});
  final DonationCase donation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final method = donation.transferTypeName(lang);
    final place = [
      donation.hospitalName,
      if (donation.governorateName != null) donation.governorateName!,
    ].join(' · ');
    return Opacity(
      opacity: donation.isCompleted ? 0.8 : 1,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('donation-${donation.id}'),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    DonationImage(url: donation.imageUrl),
                    if (donation.isCompleted)
                      PositionedDirectional(
                        top: 10,
                        start: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            t.donationDone,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        donation.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        place,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                      if (method != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.red.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            method,
                            style: const TextStyle(
                              color: AppColors.red,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      DonationProgress(donation: donation),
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
