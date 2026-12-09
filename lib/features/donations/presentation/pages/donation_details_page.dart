import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/widgets/animated_reveal.dart';
import '../../../../core/widgets/feedback_state.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/donation_case.dart';
import '../cubit/donation_details_cubit.dart';
import '../widgets/donation_card.dart';
import '../widgets/donation_receipt_upload.dart';

class DonationDetailsPage extends StatelessWidget {
  const DonationDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final s = context.watch<DonationDetailsCubit>().state;
    final d = s.donation;
    return Scaffold(
      appBar: AppBar(title: Text(d?.title ?? t.donationsTab)),
      body: s.loading
          ? const DonationDetailsSkeleton()
          : d == null
          ? ErrorState(
              message: failureMessage(t, s.failure!),
              retryLabel: t.retry,
              onRetry: () => context.read<DonationDetailsCubit>().load(),
            )
          : FadeSlideIn(child: _Body(donation: d)),
      bottomNavigationBar: d == null || d.isCompleted
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                key: const Key('donate-button'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.red,
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => _showTransfer(context, d),
                child: Text(
                  t.donateAction,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
    );
  }

  void _showTransfer(BuildContext context, DonationCase d) {
    final t = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.donationTransferTitle,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            DonationTransferDetails(donation: d),
          ],
        ),
      ),
    );
  }
}

/// كل بيانات الدفع/التحويل في مكان واحد: وسيلة الدفع، اسم الحساب،
/// الرقم مع نسخ، وملاحظة إن الدفع مش بيعدّي على السيرفر.
class DonationTransferDetails extends StatelessWidget {
  const DonationTransferDetails({super.key, required this.donation});
  final DonationCase donation;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final type = donation.transferTypeName(lang);
    if (type == null && !donation.hasTransferDetails) {
      return Text(
        t.donationTransferMissing,
        style: const TextStyle(color: AppColors.muted),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (type != null)
          Container(
            key: const Key('transfer-type'),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.red.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              type,
              style: const TextStyle(
                color: AppColors.red,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        if (donation.transferLabel != null) ...[
          const SizedBox(height: 8),
          Text(
            donation.transferLabel!,
            style: const TextStyle(color: AppColors.muted),
          ),
        ],
        if (donation.hasTransferDetails) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  donation.transferNumber!,
                  key: const Key('transfer-number'),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              OutlinedButton(
                key: const Key('copy-transfer'),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: donation.transferNumber!),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(t.donationCopied)));
                  }
                },
                child: Text(t.donationCopy),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            t.donationTransferNote,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.donation});
  final DonationCase donation;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final d = donation;
    return RefreshIndicator(
      onRefresh: () => context.read<DonationDetailsCubit>().load(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          DonationImage(url: d.imageUrl, height: 210),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    d.hospitalName,
                    if (d.governorateName != null) d.governorateName!,
                  ].join(' · '),
                  style: const TextStyle(color: AppColors.muted),
                ),
                if (d.isCompleted) ...[
                  const SizedBox(height: 8),
                  Text(
                    t.donationDone,
                    style: const TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                DonationProgress(donation: d),
                const SizedBox(height: 20),
                Text(
                  t.donationTransferTitle,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Container(
                  key: const Key('payment-method-section'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.subtle,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: DonationTransferDetails(donation: d),
                ),
                const SizedBox(height: 20),
                DonationReceiptUpload(
                  donationId: d.id,
                  receiptUrl: d.myReceiptUrl,
                ),
                const SizedBox(height: 20),
                Text(
                  t.donationStory,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(d.description, style: const TextStyle(height: 1.7)),
                if (d.reportImageUrl != null) ...[
                  const SizedBox(height: 20),
                  Text(
                    t.donationReport,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: DonationImage(url: d.reportImageUrl, height: 260),
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  t.donationUpdates,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                if (d.updates.isEmpty)
                  Text(
                    t.donationNoUpdates,
                    style: const TextStyle(color: AppColors.muted),
                  )
                else
                  for (final u in d.updates)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.subtle,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(u.text),
                            const SizedBox(height: 4),
                            Text(
                              '${u.createdAt.toLocal().year}-${u.createdAt.toLocal().month.toString().padLeft(2, '0')}-${u.createdAt.toLocal().day.toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
