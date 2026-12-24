import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/utils/maps_launcher.dart';
import '../../../home_feed/presentation/widgets/pledge_sheet.dart' show callUri;
import '../cubit/pledges_cubit.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/constants/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/request_text.dart';
import '../../../../core/widgets/animated_reveal.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/preview_ui.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../hospitals/presentation/widgets/hospital_map_button.dart';
import '../../domain/entities/blood_request.dart';
import '../cubit/my_requests_cubit.dart';
import '../cubit/blood_request_cubit.dart';
import 'blood_request_page.dart';

class MyRequestsPage extends StatefulWidget {
  const MyRequestsPage({super.key});
  @override
  State<MyRequestsPage> createState() => _MyRequestsPageState();
}

class _MyRequestsPageState extends State<MyRequestsPage> {
  @override
  void initState() {
    super.initState();
    context.read<MyRequestsCubit>().load(RequestTab.all);
  }

  void _details(BuildContext context, BloodRequest r) {
    final cubit = context.read<MyRequestsCubit>();
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (context) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: cubit),
            BlocProvider(create: (_) => getIt<PledgesCubit>()..load(r.id)),
          ],
          child: Scaffold(
            backgroundColor: Colors.white,
            appBar: AppTopBar(
              title: AppLocalizations.of(context)!.requestDetails,
            ),
            body: SafeArea(child: RequestDetails(request: r)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final locale = Localizations.localeOf(context).toString();
    final statusLabels = [
      t.filterAll,
      t.requestActive,
      t.requestComplete,
      t.requestCancelled,
    ];
    return BlocConsumer<MyRequestsCubit, MyRequestsState>(
      listenWhen: (a, b) =>
          b.actionFailure != null && a.actionFailure != b.actionFailure,
      listener: (context, state) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failureMessage(t, state.actionFailure!))),
      ),
      builder: (context, state) {
        final tab = RequestTab.values.indexOf(state.tab);
        return PreviewPage(
          title: t.myRequestsTab,
          onRefresh: () => context.read<MyRequestsCubit>().load(state.tab),
          children: [
            Row(
              children: [
                for (var i = 0; i < RequestTab.values.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(
                          statusLabels[i],
                          style: TextStyle(
                            fontSize: 12,
                            color: tab == i ? Colors.white : AppColors.ink,
                          ),
                        ),
                        selected: tab == i,
                        selectedColor: AppColors.ink,
                        onSelected: (_) => context.read<MyRequestsCubit>().load(
                          RequestTab.values[i],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (state.status == MyRequestsStatus.loading && state.items.isEmpty)
              const SkeletonColumn(count: 3)
            else if (state.status == MyRequestsStatus.failure)
              Column(
                children: [
                  Text(failureMessage(t, state.failure!)),
                  TextButton(
                    onPressed: () => context.read<MyRequestsCubit>().load(),
                    child: Text(t.retry),
                  ),
                ],
              )
            else if (state.items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  t.noRequestsYet,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
            for (final r in state.items) ...[
              FadeSlideIn(
                key: ValueKey('my-request-${r.id}'),
                index: state.items.indexOf(r),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.ink.withValues(alpha: 0.06),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: r.status == RequestStatus.open
                                  ? AppColors.red.withValues(alpha: 0.08)
                                  : const Color(0xFFF5F0ED),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              r.bloodType,
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                                color: r.status == RequestStatus.open
                                    ? AppColors.red
                                    : AppColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.bagsNeeded(r.bagsNeeded),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  urgencyLabel(t, r.urgency),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.red,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: r.status == RequestStatus.open
                                  ? const Color(0xFFEDF7F0)
                                  : const Color(0xFFF3F3F3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              requestStatusLabel(t, r.status),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: r.status == RequestStatus.open
                                    ? const Color(0xFF287447)
                                    : AppColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const AppIcon(
                            AppIcons.locationPin,
                            color: AppColors.muted,
                            size: 15,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${r.hospitalName} · ${placeLine(r, lang)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${t.requestDateLabel} ${DateFormat.yMMMd(locale).format(r.createdAt.toLocal())}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: r.bagsNeeded > 0
                            ? (r.bagsCollected / r.bagsNeeded).clamp(0.0, 1.0)
                            : 0,
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(8),
                        backgroundColor: AppColors.border,
                      ),
                      const SizedBox(height: 8),
                      if (r.status == RequestStatus.open &&
                          r.selfReportedDonatedCount > 0) ...[
                        Text(
                          t.selfReportedBanner(r.selfReportedDonatedCount),
                          key: Key('self-reported-${r.id}'),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.red,
                            fontWeight: FontWeight.w700,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${r.bagsCollected} / ${r.bagsNeeded} · ${t.bagsCollectedLabel}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  t.onTheWayCount(r.onTheWayCount),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            style: TextButton.styleFrom(
                              backgroundColor: AppColors.red.withValues(
                                alpha: 0.06,
                              ),
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () => _details(context, r),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(t.requestDetails),
                                const SizedBox(width: 4),
                                const Icon(Icons.arrow_forward_ios, size: 12),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (state.status == MyRequestsStatus.ready && !state.hasRequests)
              ElevatedButton(
                onPressed: () => context.push('/blood-request'),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const AppIcon(AppIcons.plus, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(t.createRequestAction),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Author controls: adjust bags collected, mark fulfilled, or cancel.
class RequestDetails extends StatelessWidget {
  const RequestDetails({super.key, required this.request});

  /// The request as it was when the page opened. The page shows the fresh
  /// copy from the list (after a confirmation, for example).
  final BloodRequest request;

  @override
  Widget build(BuildContext context) {
    final initial = request;
    final fresh = context.select<MyRequestsCubit, BloodRequest>((c) {
      for (final r in c.state.items) {
        if (r.id == initial.id) return r;
      }
      return initial;
    });
    return _buildDetails(context, fresh);
  }

  Widget _buildDetails(BuildContext context, BloodRequest request) {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final cubit = context.read<MyRequestsCubit>();
    final open = request.status == RequestStatus.open;
    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: () async {
        await Future.wait([
          cubit.load(cubit.state.tab),
          context.read<PledgesCubit>().load(request.id),
        ]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DetailsSection(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.red.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        request.bloodType,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: AppColors.red,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: open
                                    ? const Color(0xFFEDF7F0)
                                    : const Color(0xFFF2F2F2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                requestStatusLabel(t, request.status),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: open
                                      ? const Color(0xFF287447)
                                      : AppColors.muted,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.bagsNeeded(request.bagsNeeded),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(
                  height: 20,
                  thickness: 0.5,
                  color: Color(0xFFEDEAEA),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${request.hospitalName}\n${placeLine(request, lang)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          height: 1.7,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    HospitalMapButton(
                      compact: true,
                      showLocationNote: false,
                      showCredit: false,
                      location: request.hospitalLocation,
                      searchQuery:
                          '${request.hospitalName} ${placeLine(request, lang)}',
                    ),
                  ],
                ),
                if ((request.notes ?? '').isNotEmpty) ...[
                  const Divider(
                    height: 16,
                    thickness: 0.5,
                    color: Color(0xFFEDEAEA),
                  ),
                  Text(
                    t.requestNotesLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    request.notes!,
                    style: const TextStyle(fontSize: 13, height: 1.6),
                  ),
                ],
              ],
            ),
          ),
          if (open) ...[
            const SizedBox(height: 8),
            if (request.isMine)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(t.editBloodRequest),
                  onPressed: () async {
                    final updated = await Navigator.of(context)
                        .push<BloodRequest>(
                          MaterialPageRoute(
                            builder: (_) => BlocProvider(
                              create: (_) => getIt<BloodRequestCubit>(),
                              child: BloodRequestPage(initialRequest: request),
                            ),
                          ),
                        );
                    if (!context.mounted || updated == null) return;
                    cubit.replaceRequest(updated);
                  },
                ),
              ),
            _DetailsSection(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.bagsCollectedLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: t.decreaseBags,
                        onPressed: request.bagsCollected > 0
                            ? () {
                                cubit.setBagsCollected(
                                  request.id,
                                  request.bagsCollected - 1,
                                );
                              }
                            : null,
                        icon: const Text('−', style: TextStyle(fontSize: 22)),
                      ),
                      Text(
                        '${request.bagsCollected}',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      IconButton(
                        tooltip: t.increaseBags,
                        onPressed: request.bagsCollected < request.bagsNeeded
                            ? () {
                                cubit.setBagsCollected(
                                  request.id,
                                  request.bagsCollected + 1,
                                );
                              }
                            : null,
                        icon: const AppIcon(
                          AppIcons.plus,
                          color: AppColors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: request.bagsNeeded > 0
                          ? (request.bagsCollected / request.bagsNeeded).clamp(
                              0.0,
                              1.0,
                            )
                          : 0,
                      minHeight: 6,
                      color: AppColors.red,
                      backgroundColor: AppColors.red.withValues(alpha: 0.08),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${request.bagsCollected} / ${request.bagsNeeded}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _confirmStatus(
                            context,
                            cubit,
                            request.id,
                            RequestStatus.fulfilled,
                            t.markFulfilled,
                          ),
                          child: Text(t.markFulfilled),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _confirmStatus(
                            context,
                            cubit,
                            request.id,
                            RequestStatus.cancelled,
                            t.cancelRequest,
                          ),
                          child: Text(t.cancelRequest),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          _DetailsSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _PledgesList(),
                const Divider(
                  height: 16,
                  thickness: 0.5,
                  color: Color(0xFFEDEAEA),
                ),
                Text(
                  t.onTheWayCount(request.onTheWayCount),
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 8),
                if (open && request.selfReportedDonatedCount > 0) ...[
                  Text(
                    t.selfReportedBanner(request.selfReportedDonatedCount),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.red,
                      fontWeight: FontWeight.w700,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (open && request.isCovered) ...[
                  Text(
                    t.coveredHint,
                    key: const Key('covered-hint'),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
      ),
      )
    );
  }

  Future<void> _confirmStatus(
    BuildContext context,
    MyRequestsCubit cubit,
    int requestId,
    RequestStatus status,
    String label,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(label),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      cubit.setStatus(requestId, status);
      Navigator.pop(context);
    }
  }
}

class _DetailsSection extends StatelessWidget {
  const _DetailsSection({
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
      border: Border.all(color: AppColors.ink.withValues(alpha: 0.09)),
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}

/// Who pledged on this request. Statuses are the donors' own statements;
/// nothing here is verified.
class _PledgesList extends StatelessWidget {
  const _PledgesList();
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final s = context.watch<PledgesCubit>().state;
    if (s.loading) {
      return const Shimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonLine(widthFactor: 0.3, height: 14),
            SizedBox(height: 10),
            ShimmerBox(height: 58, radius: 14),
            SizedBox(height: 10),
            ShimmerBox(height: 58, radius: 14),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.pledgesTitle,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (s.items.isEmpty)
          Text(
            t.pledgesEmpty,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        for (final p in s.items)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                p.donorName,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.status == PledgeStatus.donated
                        ? t.pledgeDonated
                        : p.status == PledgeStatus.onTheWay
                        ? t.pledgeOnTheWay
                        : t.cancelPledge,
                  ),
                  if (p.donorPhone?.isNotEmpty == true)
                    Text(p.donorPhone!, textDirection: TextDirection.ltr),
                ],
              ),
              trailing: p.donorPhone?.isNotEmpty == true
                  ? IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: AppColors.red,
                      ),
                      tooltip: t.callRequester,
                      icon: const Icon(Icons.phone_outlined, size: 20),
                      onPressed: () async {
                        final opened = await getIt<MapsLauncher>().openLink(
                          callUri(p.donorPhone!),
                        );
                        if (!context.mounted || opened) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(t.contactOpenFailed)),
                        );
                      },
                    )
                  : null,
              leading: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  p.bloodType,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.red,
                  ),
                ),
              ),
            ),
          ),
        ],
      
    );
  }
}
