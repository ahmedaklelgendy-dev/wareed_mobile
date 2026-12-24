import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/widgets/animated_reveal.dart';
import '../../../../core/widgets/app_top_bar.dart';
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
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(), 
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
          : Container(
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: FilledButton.icon(
                  key: const Key('donate-button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.red,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.button),
                    ),
                  ),
                  onPressed: () => _showTransfer(context, d),
                  icon: const Icon(Icons.favorite_rounded, size: 20),
                  label: Text(
                    t.donateAction,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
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
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              t.donationTransferTitle,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 14),
            DonationTransferDetails(donation: d),
          ],
        ),
      ),
    );
  }
}

/// كل بيانات الدفع/التحويل في مكان واحد: وسيلة الدفع، اسم الحساب،
/// الرقم مع نسخ، وملاحظة إن الدفع مش بيعدّي على السيرفر.
class DonationTransferDetails extends StatefulWidget {
  const DonationTransferDetails({super.key, required this.donation});
  final DonationCase donation;

  @override
  State<DonationTransferDetails> createState() =>
      _DonationTransferDetailsState();
}

class _DonationTransferDetailsState extends State<DonationTransferDetails> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final donation = widget.donation;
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
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.red.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 15,
                  color: AppColors.red,
                ),
                const SizedBox(width: 6),
                Text(
                  type,
                  style: const TextStyle(
                    color: AppColors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        if (donation.transferLabel != null) ...[
          const SizedBox(height: 10),
          Text(
            donation.transferLabel!,
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (donation.hasTransferDetails) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            decoration: BoxDecoration(
              color: AppColors.subtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText(
                  donation.transferNumber!,
                  key: const Key('transfer-number'),
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    letterSpacing: 0.4,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  key: const Key('copy-transfer'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.red.withValues(alpha: 0.10),
                    foregroundColor: AppColors.red,
                    minimumSize: const Size.fromHeight(40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: donation.transferNumber!),
                    );
                    // Inline confirmation: a SnackBar would sit on top of
                    // the transfer bottom sheet.
                    if (!mounted) return;
                    setState(() => _copied = true);
                    Future<void>.delayed(const Duration(seconds: 2), () {
                      if (mounted) setState(() => _copied = false);
                    });
                  },
                  icon: Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 15,
                  ),
                  label: Text(
                    _copied ? t.donationCopied : t.donationCopy,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: AppColors.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  t.donationTransferNote,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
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
    final percent = (d.progress * 100).round();
    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: () => context.read<DonationDetailsCubit>().load(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          _Hero(donation: d, percent: percent),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.title,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.35,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.local_hospital_outlined,
                      size: 17,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        [
                          d.hospitalName,
                          if (d.governorateName != null) d.governorateName!,
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _ProgressCard(donation: d, percent: percent),
                const SizedBox(height: 24),
                _SectionTitle(
                  icon: Icons.account_balance_wallet_outlined,
                  title: t.donationTransferTitle,
                ),
                const SizedBox(height: 10),
                _Card(
                  child: DonationTransferDetails(
                    key: const Key('payment-method-section'),
                    donation: d,
                  ),
                ),
                const SizedBox(height: 14),
                _Card(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                  child: DonationReceiptUpload(
                    donationId: d.id,
                    receiptUrl: d.myReceiptUrl,
                  ),
                ),
                const SizedBox(height: 24),
                _SectionTitle(
                  icon: Icons.menu_book_outlined,
                  title: t.donationStory,
                ),
                const SizedBox(height: 10),
                _Card(
                  child: Text(
                    d.description,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.7,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                if (d.reportImageUrl != null) ...[
                  const SizedBox(height: 24),
                  _SectionTitle(
                    icon: Icons.description_outlined,
                    title: t.donationReport,
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    child: DonationImage(url: d.reportImageUrl, height: 260),
                  ),
                ],
                const SizedBox(height: 24),
                _SectionTitle(
                  icon: Icons.update_rounded,
                  title: t.donationUpdates,
                ),
                const SizedBox(height: 12),
                if (d.updates.isEmpty)
                  _Card(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.hourglass_empty_rounded,
                          size: 18,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            t.donationNoUpdates,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (var i = 0; i < d.updates.length; i++)
                    _UpdateTile(
                      update: d.updates[i],
                      isLast: i == d.updates.length - 1,
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.donation, required this.percent});
  final DonationCase donation;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final d = donation;
    return Stack(
      children: [
        DonationImage(url: d.imageUrl, height: 230),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.28),
                ],
                stops: const [0.55, 1],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: 14,
          bottom: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: d.isCompleted ? AppColors.success : AppColors.red,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  d.isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.favorite_rounded,
                  size: 15,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  d.isCompleted ? t.donationDone : '$percent%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.donation, required this.percent});
  final DonationCase donation;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final d = donation;
    final accent = d.isCompleted ? AppColors.success : AppColors.red;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: 22,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.subtle,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.people_outline_rounded,
                      size: 15,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      t.donationDonorsCount(d.donorsCount),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              key: const Key('donation-progress'),
              value: d.progress,
              minHeight: 10,
              backgroundColor: AppColors.subtle,
              color: accent,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            t.donationRaised(_money(d.collectedAmount), _money(d.goalAmount)),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.red.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: AppColors.red),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _UpdateTile extends StatelessWidget {
  const _UpdateTile({required this.update, required this.isLast});
  final DonationUpdate update;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final date = update.createdAt.toLocal();
    final dateText =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 11,
                height: 11,
                margin: const EdgeInsets.only(top: 4),
                decoration: const BoxDecoration(
                  color: AppColors.red,
                  shape: BoxShape.circle,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: AppColors.border),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: _Card(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      update.text,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          dateText,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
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
