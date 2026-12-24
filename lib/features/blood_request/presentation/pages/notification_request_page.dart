import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/request_text.dart';
import '../../../../core/widgets/animated_reveal.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/preview_ui.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../home_feed/presentation/cubit/feed_cubit.dart';
import '../../../home_feed/presentation/widgets/pledge_sheet.dart';
import '../../../hospitals/presentation/widgets/hospital_map_button.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../data/models/blood_request_model.dart';
import '../../domain/entities/blood_request.dart';
import '../cubit/pledges_cubit.dart';
import 'my_requests_page.dart';

class NotificationRequestPage extends StatefulWidget {
  const NotificationRequestPage({super.key, required this.id});
  final int id;

  @override
  State<NotificationRequestPage> createState() =>
      _NotificationRequestPageState();
}

class _NotificationRequestPageState extends State<NotificationRequestPage> {
  late Future<BloodRequest> _request = _load();
  bool _busy = false;

  Future<BloodRequest> _load() async => BloodRequestModel.fromJson(
    await getIt<ApiClient>().get(ApiConstants.request(widget.id)),
  );

  Future<void> _donate(BloodRequest request) async {
    if (_busy || request.isMine ||
        request.myPledge == PledgeStatus.donated) {
      return;
    }
    // Same availability gating as the feed cards: no new pledge while
    // unavailable; an existing pledge may still be reported/cancelled.
    final needsPledge = request.myPledge == null ||
        request.myPledge == PledgeStatus.cancelled;
    if (needsPledge &&
        !(context.read<ProfileCubit>().state.profile?.isAvailable ?? true)) {
      return;
    }
    setState(() => _busy = true);
    final feed = context.read<FeedCubit>();
    var current = request;
    if (current.myPledge == null ||
        current.myPledge == PledgeStatus.cancelled) {
      final updated = await feed.pledge(current.id);
      if (!mounted) return;
      if (updated == null) {
        final failure = feed.state.actionFailure;
        if (failure != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                failureMessage(AppLocalizations.of(context)!, failure),
              ),
            ),
          );
        }
        setState(() => _busy = false);
        return;
      }
      current = updated;
      setState(() => _request = Future.value(current));
    }
    final action = await showPledgeSheet(context, current);
    if (!mounted) return;
    BloodRequest? updated;
    if (action == PledgeAction.donated) {
      updated = await feed.reportDonated(current.id);
    } else if (action == PledgeAction.cancel) {
      updated = await feed.cancelPledge(current.id);
    }
    if (!mounted) return;
    if (action != null && updated == null && feed.state.actionFailure != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failureMessage(
              AppLocalizations.of(context)!,
              feed.state.actionFailure!,
            ),
          ),
        ),
      );
    }
    if (updated != null) {
      final t = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == PledgeAction.donated
                ? t.donatedThanks
                : t.pledgeCancelledMsg,
          ),
        ),
      );
    }
    if (action == PledgeAction.donated && updated != null) {
      context.read<ProfileCubit>().load();
    }
    setState(() {
      _busy = false;
      if (action != null) _request = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final profile = context.watch<ProfileCubit>().state.profile;
    return Scaffold(
      appBar: AppTopBar(title: t.requestDetails),
      body: SafeArea(
        child: FutureBuilder<BloodRequest>(
          future: _request,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const RequestDetailsSkeleton();
            }
            if (snapshot.hasError || !snapshot.hasData) {
              final error = snapshot.error;
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      error is ApiException
                          ? failureMessage(t, error.failure)
                          : t.loadMoreFailed,
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: () => setState(() => _request = _load()),
                      child: Text(t.retry),
                    ),
                  ],
                ),
              );
            }
            final request = snapshot.data!;
            if (request.isMine) {
              return BlocProvider(
                create: (_) => getIt<PledgesCubit>()..load(request.id),
                child: RequestDetails(request: request),
              );
            }
            return RefreshIndicator(
              color: AppColors.red,
              onRefresh: () async {
                final refreshed = _load();
                setState(() => _request = refreshed);
                await refreshed;
              },
              child: FadeSlideIn(
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                  PreviewCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request.bloodType,
                          textDirection: TextDirection.ltr,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.bagsNeeded(request.bagsNeeded),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(request.hospitalName),
                        Text(placeLine(request, lang)),
                        const SizedBox(height: 8),
                        HospitalMapButton(
                          location: request.hospitalLocation,
                          searchQuery:
                              '${request.hospitalName} ${placeLine(request, lang)}',
                          showLocationNote: false,
                          showCredit: false,
                          compact: true,
                        ),
                        if (request.notes != null &&
                            request.notes!.trim().isNotEmpty) ...[
                          const Divider(),
                          Text(request.notes!),
                        ],
                      ],
                    ),
                  ),
                  if (request.status == RequestStatus.open &&
                      request.myPledge != PledgeStatus.donated) ...[
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed:
                          _busy ||
                              (request.myPledge != PledgeStatus.onTheWay &&
                                  !(profile?.isAvailable ?? true))
                          ? null
                          : () => _donate(request),
                      child: Text(
                        request.myPledge == PledgeStatus.onTheWay
                            ? t.viewPledge
                            : t.iWillDonate,
                      ),
                    ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
