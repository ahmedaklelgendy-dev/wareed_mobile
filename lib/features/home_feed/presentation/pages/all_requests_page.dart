import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/request_text.dart';
import '../../../../core/utils/share_service.dart';
import '../../../../core/widgets/animated_reveal.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../blood_request/domain/entities/blood_request.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../domain/entities/home_data.dart';
import '../cubit/feed_cubit.dart';
import '../widgets/feed_cards.dart';
import '../widgets/pledge_sheet.dart';

/// Full list of blood requests, opened from "See all" on Home.
/// Shares the app-wide [FeedCubit] with Home and loads the unfiltered feed.
class AllRequestsPage extends StatefulWidget {
  const AllRequestsPage({super.key});

  @override
  State<AllRequestsPage> createState() => _AllRequestsPageState();
}

class _AllRequestsPageState extends State<AllRequestsPage> {
  late final FeedCubit _feed;
  late final FeedQuery _homeQuery;
  bool _donating = false;

  /// All requests in ALL governorates, unfiltered. Home's query (with the
  /// chosen governorate) is restored on the way back so Home does not
  /// forget the area or re-show the guest spotlight.
  void _loadAll() => _feed.load(const FeedQuery());

  @override
  void initState() {
    super.initState();
    _feed = context.read<FeedCubit>();
    _homeQuery = _feed.state.query;
    _feed.saveSnapshot();
    _loadAll(); 
  }

  @override
  void dispose() {
    // Put Home's feed back instantly, then refresh it quietly behind the
    // scenes so returning shows no loading flash or stale list.
    _feed.restoreSnapshot();
    _feed.load(_homeQuery, true);
    super.dispose();
  }

  void _snack(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _donate(BloodRequest r) async {
    if (_donating) return;
    _donating = true;
    try {
      await _donateOnce(r);
    } finally {
      _donating = false;
    }
  }

  Future<void> _donateOnce(BloodRequest r) async {
    if (r.isMine || r.myPledge == PledgeStatus.donated) return;
    final needsPledge =
        r.myPledge == null || r.myPledge == PledgeStatus.cancelled;
    if (needsPledge &&
        !(context.read<ProfileCubit>().state.profile?.isAvailable ?? true)) {
      return;
    }
    final feed = context.read<FeedCubit>();
    var current = r;
    if (r.myPledge == null || r.myPledge == PledgeStatus.cancelled) {
      final pledged = await feed.pledge(r.id);
      if (!mounted) return;
      if (pledged == null) {
        final f = feed.state.actionFailure;
        if (f != null) _snack(failureMessage(AppLocalizations.of(context)!, f));
        return;
      }
      current = pledged;
      if (mounted) _snack(AppLocalizations.of(context)!.pledgeDone);
    }
    if (!mounted) return;
    final action = await showPledgeSheet(context, current);
    if (!mounted || action == null) return;
    final t = AppLocalizations.of(context)!;
    if (action == PledgeAction.donated) {
      final done = await feed.reportDonated(current.id);
      if (!mounted) return;
      if (done != null) {
        _snack(t.donatedThanks);
        context.read<ProfileCubit>().load();
      } else if (feed.state.actionFailure != null) {
        _snack(failureMessage(t, feed.state.actionFailure!));
      }
    } else if (action == PledgeAction.cancel) {
      final done = await feed.cancelPledge(current.id);
      if (!mounted) return;
      if (done != null) {
        _snack(t.pledgeCancelledMsg);
      } else if (feed.state.actionFailure != null) {
        _snack(failureMessage(t, feed.state.actionFailure!));
      }
    }
  }

  Future<void> _share(BloodRequest r) async {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final text = shareText(t, r, lang);
    try {
      await getIt<ShareService>().shareText(text);
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) _snack(t.shareFailedCopied);
    }
  }

  Future<void> _report(BloodRequest r) async {
    final t = AppLocalizations.of(context)!;
    final reason = await showModalBottomSheet<ReportReason>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) {
        final labels = {
          ReportReason.spam: t.reportSpam,
          ReportReason.fake: t.reportFake,
          ReportReason.abusive: t.reportAbusive,
          ReportReason.sensitiveInfo: t.reportSensitive,
          ReportReason.other: t.reportOther,
        };
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.reportTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              for (final e in labels.entries)
                ListTile(
                  title: Text(e.value),
                  onTap: () => Navigator.pop(sheet, e.key),
                ),
            ],
          ),
        );
      },
    );
    if (reason == null || !mounted) return;
    final feed = context.read<FeedCubit>();
    final ok = await feed.report(ReportTarget.request, r.id, reason);
    if (!mounted) return;
    if (ok) {
      _snack(t.reportDone);
    } else if (feed.state.actionFailure != null) {
      _snack(failureMessage(t, feed.state.actionFailure!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final feed = context.watch<FeedCubit>().state;
    final profile = context.watch<ProfileCubit>().state.profile;
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      backgroundColor: AppColors.subtle,
      appBar: AppTopBar(
        title: t.showAllRequests,
        backgroundColor: AppColors.subtle,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 512),
          child: RefreshIndicator(
            color: AppColors.red,
            onRefresh: () async => _loadAll(), 
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 6, 2, 2), 
                  child: Row(
                    children: [

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lang == 'ar'
                                  ? 'كل طلبات الدم'
                                  : 'All blood requests',
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              lang == 'ar'
                                  ? 'في كل المحافظات'
                                  : 'Across all governorates',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          Text(
                            '${feed.requests.length}${feed.requestsNext != null ? '+' : ''}',
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            lang == 'ar' ? 'طلب' : 'requests',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (feed.status == FeedStatus.loading &&
                    feed.requests.isEmpty)
                  const SkeletonColumn(count: 4)
                else if (feed.status == FeedStatus.failure)
                  Padding(
                    padding: const EdgeInsets.only(top: 90),
                    child: Column(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFCECEF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.cloud_off_rounded,
                            color: AppColors.red,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          failureMessage(t, feed.failure!),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: _loadAll,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.red,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadii.button,
                              ),
                            ),
                          ),
                          child: Text(t.retry),
                        ),
                      ],
                    ),
                  )
                else if (feed.requests.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 90),
                    child: Column(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFCECEF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.bloodtype_outlined,
                            color: AppColors.red,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          t.noRequestsYet,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: _loadAll,
                          child: Text(t.noRequestsRefresh),
                        ),
                      ],
                    ),
                  )
                else ...[
                  for (var i = 0; i < feed.requests.length; i++) ...[
                    FadeSlideIn(
                      key: ValueKey('all-request-${feed.requests[i].id}'),
                      index: i,
                      child: CompactRequestCard(
                        request: feed.requests[i],
                        highlightUrgent: true,
                        canDonate: profile?.isAvailable ?? true,
                        onDonate: () => _donate(feed.requests[i]),
                        onShare: () => _share(feed.requests[i]),
                        onReport: () => _report(feed.requests[i]),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (feed.requestsNext != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 8),
                      child: OutlinedButton(
                        onPressed: feed.loadingMore
                            ? () {}
                            : () => context.read<FeedCubit>().loadMore(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.red,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppRadii.button,
                            ),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: feed.loadingMore
                            ? const AppLoader(size: 20)
                            : Text(t.loadMore),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
