import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/device_location.dart';
import '../../../../core/utils/egypt_locations.dart';
import '../../../../core/utils/maps_launcher.dart';
import '../../../../core/widgets/animated_reveal.dart';
import '../../../../core/widgets/egypt_location_fields.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/request_text.dart';
import '../../../blood_request/domain/entities/blood_request.dart';
import '../../../donations/presentation/cubit/donor_ticker_cubit.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/share_service.dart';
import '../../../../core/utils/push_registrar.dart';
import '../../domain/entities/home_data.dart';
import '../cubit/feed_cubit.dart';
import '../widgets/feed_cards.dart';
import '../widgets/home_redesign_widgets.dart';
import '../widgets/pledge_sheet.dart';

class HomeFeedPage extends StatefulWidget {
  const HomeFeedPage({super.key});
  @override
  State<HomeFeedPage> createState() => _HomeFeedPageState();
}

class _HomeFeedPageState extends State<HomeFeedPage>
    with SingleTickerProviderStateMixin {
  static const _filters = RequestFilter.values;

  /// Phone position, kept only in memory after the user taps "closest first".
  /// Never sent to the server.
  ({double lat, double lon})? _position;
  bool _sortByDistance = false;
  bool _locating = false;

  /// Governorate + district picked in the area sheet when the profile has
  /// none yet (guests cannot save it to their profile). Static so the pick
  /// survives navigating away and back within the session.
  static String? _sessionGovernorateId;
  static String? _sessionGovernorateName;
  static String? _sessionDistrictName;
  static String? _lastAuthKey;
  static int _sessionGeneration = 0;
  String? get _chosenGovernorateId => _sessionGovernorateId;
  set _chosenGovernorateId(String? v) => _sessionGovernorateId = v;
  String? get _chosenGovernorateName => _sessionGovernorateName;
  set _chosenGovernorateName(String? v) => _sessionGovernorateName = v;
  String? get _chosenDistrictName => _sessionDistrictName;
  set _chosenDistrictName(String? v) => _sessionDistrictName = v;

  /// Guest spotlight: the whole screen dims except the location row.
  final GlobalKey _locationRowKey = GlobalKey();
  final GlobalKey _requestBloodKey = GlobalKey();
  static bool _requestSpotlightDone = false;
  static bool _areaSpotlightDone = false;
  String _spotlightKind = 'area';
  int _spotlightRetries = 0;
  OverlayEntry? _guestSpotlight;
  Rect? _spotlightHole;
  bool _spotlightDismissed = false;
  bool _spotlightScheduled = false;
  bool _updatingAvailability = false;
  bool _donating = false;

  Future<void> _setAvailability(bool value) async {
    if (_updatingAvailability) return;
    setState(() => _updatingAvailability = true);
    final cubit = context.read<ProfileCubit>();
    final ok = await cubit.update(ProfileUpdate(isAvailable: value));
    if (!mounted) return;
    setState(() => _updatingAvailability = false);
    if (!ok && cubit.state.actionFailure != null) {
      _snack(
        failureMessage(
          AppLocalizations.of(context)!,
          cubit.state.actionFailure!,
        ),
      );
    }
  }

  final _urgentIndex = ValueNotifier<int>(0);
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  String? _selectedBloodType;

  /// The pinned title + search bar slides away while scrolling down and comes
  /// back after a 1-second delay when scrolling up (canceled if scrolling down
  /// resumes before the delay elapses).
  bool _headerHidden = false;
  double _lastScrollOffset = 0;
  Timer? _headerRevealTimer;

  /// 1 = header fully visible, 0 = tucked away above the feed.
  late final AnimationController _headerReveal;

  void _cancelHeaderRevealTimer() {
    _headerRevealTimer?.cancel();
    _headerRevealTimer = null;
  }

  void _scheduleHeaderReveal() {
    if (!_headerHidden || (_headerRevealTimer?.isActive ?? false)) return;
    _headerRevealTimer = Timer(const Duration(seconds: 1), () {
      _headerRevealTimer = null;
      if (!mounted || !_headerHidden) return;
      _setHeaderHidden(false);
    });
  }

  void _setHeaderHidden(bool hidden) {
    _cancelHeaderRevealTimer();
    if (_headerHidden == hidden) return;
    setState(() => _headerHidden = hidden);
    if (MediaQuery.disableAnimationsOf(context)) {
      _headerReveal.value = hidden ? 0 : 1;
      return;
    }
    _headerReveal.animateTo(
      hidden ? 0 : 1,
      duration: Duration(milliseconds: hidden ? 260 : 420),
      curve: hidden ? Curves.easeInOutCubic : Curves.easeOutQuart,
    );
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final offset = position.pixels;
    // The header's own slide changes the viewport height and can nudge the
    // scroll offset; ignore those frames so the animation never stutters.
    if (_headerReveal.isAnimating) {
      _lastScrollOffset = offset;
      return;
    }
    final delta = offset - _lastScrollOffset;
    if (offset <= 8) {
      _lastScrollOffset = offset;
      _setHeaderHidden(false);
      return;
    }
    // If the user resumes scrolling down while a reveal is pending, cancel it.
    if (delta > 8 && _headerRevealTimer != null) {
      _cancelHeaderRevealTimer();
    }
    // Do not hide when there is barely anything left to scroll: collapsing the
    // header would grow the viewport and clamp the list back to the top.
    if (delta > 16 &&
        offset > 60 &&
        position.extentAfter > 160 &&
        !_headerHidden) {
      _setHeaderHidden(true);
      // Hiding the header grows the viewport; on a short list that can clamp
      // the scroll position back to the top without another callback, which
      // would leave the header stuck out of view.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_headerHidden) return;
        if (!_scrollController.hasClients) return;
        final pos = _scrollController.position;
        if (pos.pixels <= 8 || pos.maxScrollExtent <= 8) {
          _setHeaderHidden(false);
        }
      });
    } else if (delta < -16 && _headerHidden) {
      _scheduleHeaderReveal();
    }
    // Only reset the reference after a real direction change, so small
    // back-and-forth jitters do not flip the header.
    if (delta.abs() > 16) _lastScrollOffset = offset;
  }

  @override
  void dispose() {
    _removeGuestSpotlight();
    _searchDebounce?.cancel();
    _cancelHeaderRevealTimer();
    _urgentIndex.dispose();
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _headerReveal.dispose();
    super.dispose();
  }

  void _applyQuery({
    RequestFilter? filter,
    String? bloodType,
    bool clearBloodType = false,
    Urgency? urgency,
    bool clearUrgency = false,
    String? search,
    String? governorateId,
    String? districtId,
  }) {
    final current = context.read<FeedCubit>().state.query;
    final nextSearch = (search ?? _searchQuery).trim();
    final nextBlood = clearBloodType ? null : (bloodType ?? _selectedBloodType);
    final nextUrgency = clearUrgency ? null : (urgency ?? current.urgency);
    context.read<FeedCubit>().load(
      FeedQuery(
        filter: filter ?? current.filter,
        bloodType: nextBlood,
        urgency: nextUrgency,
        search: nextSearch.isEmpty ? null : nextSearch,
        governorateId: governorateId ?? current.governorateId,
        districtId: districtId ?? current.districtId,
      ),
    );
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _applyQuery(search: value);
    });
  }

  Future<void> _callOrDonate(BloodRequest r) async {
    final phone = r.contactPhone?.trim();
    if (phone != null && phone.isNotEmpty) {
      final uri = Uri(scheme: 'tel', path: phone);
      try {
        if (await launchUrl(uri)) return;
      } catch (_) {}
    }
    await _donate(r);
  }

  void _openFilterSheet(FeedState feed, List<String> filterLabels) {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final selected = _filters.indexOf(feed.query.filter);
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              lang == 'ar' ? 'تصفية الطلبات' : 'Filter requests',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: homeDark,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var index = 0; index < _filters.length; index++)
                  ChoiceChip(
                    label: Text(filterLabels[index]),
                    selected: selected == index,
                    showCheckmark: false,
                    selectedColor: homeDark,
                    backgroundColor: homeSoftBg,
                    labelStyle: TextStyle(
                      color: selected == index ? Colors.white : homeDark,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: const StadiumBorder(),
                    side: BorderSide.none,
                    onSelected: (_) {
                      Navigator.pop(sheetContext);
                      _applyQuery(filter: _filters[index]);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              lang == 'ar' ? 'درجة الاستعجال' : 'Urgency',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: homeDark,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final u in Urgency.values)
                  ChoiceChip(
                    label: Text(urgencyLabel(t, u)),
                    selected: feed.query.urgency == u,
                    showCheckmark: false,
                    selectedColor: homeCrimson,
                    backgroundColor: homeSoftBg,
                    labelStyle: TextStyle(
                      color: feed.query.urgency == u ? Colors.white : homeDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: const StadiumBorder(),
                    side: BorderSide.none,
                    onSelected: (_) {
                      Navigator.pop(sheetContext);
                      final same = feed.query.urgency == u;
                      _applyQuery(urgency: same ? null : u, clearUrgency: same);
                    },
                  ),
              ],
            ),
            if (feed.query.hasFilters) ...[
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _searchDebounce?.cancel();
                    setState(() {
                      _selectedBloodType = null;
                      _searchQuery = '';
                      _searchController.clear();
                    });
                    // Clear filters but keep the chosen governorate.
                    context.read<FeedCubit>().load(
                      FeedQuery(
                        governorateId: feed.query.governorateId,
                        districtId: feed.query.districtId,
                      ),
                    );
                  },
                  child: Text(
                    lang == 'ar' ? 'مسح كل الفلاتر' : 'Clear all filters',
                    style: const TextStyle(color: homeCrimson),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.border),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                _sortByDistance
                    ? Icons.near_me_rounded
                    : Icons.near_me_outlined,
                color: homeCrimson,
              ),
              title: Text(
                _sortByDistance ? t.sortByDistanceOn : t.sortByDistance,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              trailing: Switch.adaptive(
                value: _sortByDistance,
                activeTrackColor: homeCrimson,
                onChanged: (_) {
                  Navigator.pop(sheetContext);
                  _toggleDistance();
                },
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _toggleDistance();
              },
            ),
          ],
        ),
        ),
      ),
    );
  }

  Future<void> _openNearbyMap(List<BloodRequest> allRequests) async {
    // 1) No governorate yet: pick one first from the bottom sheet.
    var governorateId = _areaGovernorateId(); 
    if (governorateId == null || governorateId.isEmpty) {
      governorateId = await _chooseLocation();
      if (!mounted || governorateId == null || governorateId.isEmpty) return;
    }
    // 2) Ask for location. If the user does not turn it on, that is fine:
    //    the map still opens on a hospital in their governorate that has a
    //    blood request. Only going to system settings stops here.
    if (!await _ensureLocation(proceedWithout: true)) return;
    if (!mounted) return;
    final withPin =
        allRequests
            .where(
              (r) =>
                  r.hospitalLocation != null &&
                  r.governorateId == governorateId,
            )
            .toList()
          ..sort((a, b) {
            final da = _distanceTo(a) ?? double.infinity;
            final db = _distanceTo(b) ?? double.infinity;
            return da.compareTo(db);
          });
    if (withPin.isNotEmpty) {
      final loc = withPin.first.hospitalLocation!;
      await getIt<MapsLauncher>().openCoordinates(loc.latitude, loc.longitude);
      return;
    }
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    _snack(
      isAr
          ? 'مفيش مستشفى فيها طلب دم في محافظتك دلوقتي'
          : 'No hospital with a blood request in your governorate right now',
    );
  }

  Future<void> _toggleDistance() async {
    if (_sortByDistance) {
      setState(() => _sortByDistance = false);
      return;
    }
    await _ensureLocation();
  }

  /// Makes sure [_position] is known, prompting for permission when needed.
  /// Returns whether the caller should continue: true when the position is
  /// known, or when [proceedWithout] is set and the user chose not to turn
  /// location on. Going to system settings returns false.
  Future<bool> _ensureLocation({bool proceedWithout = false}) async {
    final t = AppLocalizations.of(context)!;
    if (_position != null) {
      setState(() => _sortByDistance = true);
      return true;
    }
    setState(() => _locating = true);
    final loc = getIt<DeviceLocation>();
    final r = await loc.current();
    if (!mounted) return false;
    setState(() => _locating = false);
    if (r.outcome == LocationOutcome.ok) {
      setState(() {
        _position = (lat: r.latitude!, lon: r.longitude!);
        _sortByDistance = true;
      });
      return true;
    }
    if (loc is GeolocatorDeviceLocation &&
        r.outcome != LocationOutcome.failed) {
      final action = await _showLocationDialog(loc, r.outcome);
      if (!mounted) return false;
      if (action == 'allow') {
        // Permission prompt again; continue either way when allowed to.
        final retry = await loc.current();
        if (!mounted) return false;
        if (retry.outcome == LocationOutcome.ok) {
          setState(() {
            _position = (lat: retry.latitude!, lon: retry.longitude!);
            _sortByDistance = true;
          });
          return true;
        }
        return proceedWithout;
      }
      // 'settings': the user left for system settings, stop here.
      // 'cancel': they do not want location on; continue without it.
      return proceedWithout && action == 'cancel';
    }
    if (proceedWithout) return true;
    final message = switch (r.outcome) {
      LocationOutcome.denied => t.locationDenied,
      LocationOutcome.deniedForever => t.locationDeniedForever,
      LocationOutcome.serviceOff => t.locationServiceOff,
      _ => t.locationFailed,
    };
    // GPS off / permission blocked: offer the matching system settings.
    // Otherwise fall back to the manual area picker.
    final settingsAction =
        loc is GeolocatorDeviceLocation &&
            (r.outcome == LocationOutcome.serviceOff ||
                r.outcome == LocationOutcome.deniedForever)
        ? SnackBarAction(
            label: t.settingsTitle,
            onPressed: () => r.outcome == LocationOutcome.serviceOff
                ? loc.openLocationSettings()
                : loc.openAppSettings(),
          )
        : SnackBarAction(label: t.changeMyArea, onPressed: _chooseLocation);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), action: settingsAction),
    );
    return false;
  }

  /// Returns 'allow', 'settings', or 'cancel'.
  Future<String> _showLocationDialog(
    GeolocatorDeviceLocation loc,
    LocationOutcome outcome,
  ) async {
    final t = AppLocalizations.of(context)!;
    final body = switch (outcome) {
      LocationOutcome.serviceOff => t.locationServiceOffBody,
      LocationOutcome.denied => t.locationDeniedBody,
      _ => t.locationBlockedBody,
    };
    final actionLabel = outcome == LocationOutcome.denied
        ? t.allowLocationAction
        : t.openSettingsAction;
    String onAction() {
      switch (outcome) {
        case LocationOutcome.serviceOff:
          loc.openLocationSettings();
          return 'settings';
        case LocationOutcome.denied:
          return 'allow';
        default:
          loc.openAppSettings();
          return 'settings';
      }
    }
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.hero),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.subtle,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_off_rounded,
                color: AppColors.red,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              t.locationBlockedTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.6,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.red,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.button),
                  ),
                ),
                onPressed: () => Navigator.pop(dialogContext, onAction()),
                icon: const Icon(Icons.settings_rounded, size: 20),
                label: Text(
                  actionLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'cancel'),
              child: Text(
                t.cancelAction,
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
    return result ?? 'cancel';
  }

  double? _distanceTo(BloodRequest r) {
    final p = _position;
    final h = r.hospitalLocation;
    if (p == null || h == null) return null;
    return distanceKm(p.lat, p.lon, h.latitude, h.longitude);
  }

  @override
  void initState() {
    super.initState();
    _headerReveal = AnimationController(
      vsync: this,
      value: 1,
      duration: const Duration(milliseconds: 240),
    );
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) getIt<PushRegistrar>().onSignedIn();
    });
    _prefetchLocationIfPermitted();
    context.read<ProfileCubit>().load(reuseExisting: true).then((_) {
      if (!mounted) return;
      // Registered users: home follows the governorate saved in profile.
      final govId = context
          .read<ProfileCubit>()
          .state
          .profile
          ?.governorateId;
      final query = context.read<FeedCubit>().state.query;
      if (govId != null && govId.isNotEmpty && query.governorateId == null) {
        _applyQuery(governorateId: govId);
      }
    });
    _restoreChosenAreaName();
    final query = context.read<FeedCubit>().state.query;
    context.read<FeedCubit>().load(query); 
  }

  Future<void> _prefetchLocationIfPermitted() async {
    final loc = getIt<DeviceLocation>();
    if (loc is! GeolocatorDeviceLocation) return;
    final r = await loc.currentIfPermitted();
    if (!mounted || r.outcome != LocationOutcome.ok) return;
    setState(() {
      _position = (lat: r.latitude!, lon: r.longitude!);
    });
  }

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
    // The urgent card's Call button falls through to here when there is
    // no phone to dial, so re-check the card's gating: never re-open the
    // sheet for an already-donated (or own) request, and never start a
    // new pledge while unavailable. An existing pledge may still be
    // reported/cancelled while unavailable.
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

  Future<void> _report(ReportTarget target, int id) async {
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
                  key: Key('report-${e.key.name}'),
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
    final ok = await feed.report(target, id, reason);
    if (!mounted) return;
    if (ok) {
      _snack(t.reportDone);
    } else if (feed.state.actionFailure != null) {
      _snack(failureMessage(t, feed.state.actionFailure!));
    }
  }

  void _snack(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  void _removeGuestSpotlight() {
    _guestSpotlight?.remove();
    _guestSpotlight = null;
  }

  /// The area in effect app-wide: profile first, then the local pick, then
  /// the feed filter (which survives navigating away and back).
  String? _areaGovernorateId() {
    final profileId = context
        .read<ProfileCubit>()
        .state
        .profile
        ?.governorateId;
    if (profileId != null && profileId.isNotEmpty) return profileId;
    if (_chosenGovernorateId != null) return _chosenGovernorateId;
    final queryId = context.read<FeedCubit>().state.query.governorateId;
    return (queryId != null && queryId.isNotEmpty) ? queryId : null;
  }

  static const _areaStorage = FlutterSecureStorage();

  Future<void> _restoreChosenAreaName() async {
    final generation = _sessionGeneration;
    try {
      final done = await _areaStorage.read(key: 'spotlight_request_done');
      if (generation != _sessionGeneration) return;
      if (done == '1') _requestSpotlightDone = true;
      final areaDone = await _areaStorage.read(key: 'spotlight_area_done');
      if (generation != _sessionGeneration) return;
      if (areaDone == '1') _areaSpotlightDone = true;
    } catch (_) {}
    if (_chosenGovernorateName != null) return;
    // Guest area is kept on the device (the backend blocks guest profile
    // edits); logout wipes secure storage, so it clears with the session.
    try {
      final savedId = await _areaStorage.read(key: 'area_governorate_id');
      if (savedId != null && savedId.isNotEmpty && mounted) {
        final govName = await _areaStorage.read(key: 'area_governorate_name');
        final districtName = await _areaStorage.read(key: 'area_district_name');
        if (!mounted) return;
        setState(() {
          _chosenGovernorateId = savedId;
          _chosenGovernorateName = govName;
          _chosenDistrictName = districtName;
        });
        _applyQuery(governorateId: savedId);
        _removeGuestSpotlight();
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    final id = context.read<FeedCubit>().state.query.governorateId;
    if (id == null || id.isEmpty) return;
    try {
      final locations = await EgyptLocations.load();
      if (!mounted) return;
      final lang = Localizations.localeOf(context).languageCode;
      for (final g in locations.governorates) {
        if (g.id == id) {
          setState(() {
            _chosenGovernorateId = id;
            _chosenGovernorateName = g.name(lang);
          });
          return;
        }
      }
    } catch (_) {}
  }

  /// For a guest who has not picked an area yet, dim the whole screen
  /// except the "اختر منطقتك" row, with a hint under it.
  Rect? _locationHole() {
    // Computed from the header layout directly: measuring the row through
    // its GlobalKey lands offset because of the header reveal transform.
    // Header: top padding 10, greeting line, 2 gap, then the location row.
    final media = MediaQuery.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final label = isAr ? 'اختر منطقتك' : 'Select your area';
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout(maxWidth: 220);
    // icon 17 + gap 4 + text + gap 2 + arrow 18, plus inflate padding.
    final rowWidth = 17 + 4 + painter.width + 2 + 18;
    final contentWidth = media.size.width > 512 ? 512.0 : media.size.width;
    final contentLeft = (media.size.width - contentWidth) / 2;
    final top = media.padding.top + 10 + 15 + 2;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final left = isRtl
        ? contentLeft + contentWidth - 16 - rowWidth
        : contentLeft + 16;
    // Tight vertically so the hole stays off the greeting line above.
    return Rect.fromLTWH(left - 6, top + 1, rowWidth + 12, 28); 
  }

  Rect? _requestBloodHole() {
    final box =
        _requestBloodKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return (box.localToGlobal(Offset.zero) & box.size)
        .inflate(4)
        .translate(0, -40); 
  }

  void _maybeShowGuestSpotlight() {
    if (!mounted || _spotlightScheduled) return;
    if (_guestSpotlight != null) {
      // Keep the hole glued to its target (layout/hot-reload shifts).
      final hole = _spotlightKind == 'request'
          ? _requestBloodHole()
          : _locationHole();
      if (hole != null && hole != _spotlightHole) {
        _spotlightHole = hole;
        _guestSpotlight!.markNeedsBuild();
      }
      return;
    } 
    // Wait for the header reveal animation and the saved area/profile to
    // load, so the spotlight never flashes for users who already picked
    // an area.
    _spotlightScheduled = true;
    Future<void>.delayed(const Duration(milliseconds: 1000), () {
      _spotlightScheduled = false;
      _showGuestSpotlight();
    });
  }

  void _showGuestSpotlight() {
    if (!mounted || _guestSpotlight != null) return;
    final user = context.read<AuthCubit>().state.user;
    if (user == null) return;
    // Registered: wait for the profile so we know if an area is saved.
    if (!user.isGuest &&
        context.read<ProfileCubit>().state.profile == null &&
        _spotlightRetries < 4) {
      _spotlightRetries++;
      Future<void>.delayed(
        const Duration(milliseconds: 600),
        _showGuestSpotlight,
      );
      return;
    } 
    final hasArea = _areaGovernorateId() != null;
    // Step 1 (once): pick an area. Step 2 (once): the اطلب دم quick
    // action. Both for guests and registered users.
    final kind = (!hasArea && !_areaSpotlightDone)
        ? 'area'
        : (!_requestSpotlightDone ? 'request' : null); 
    if (kind == null) return;
    _spotlightKind = kind;
    final hole = kind == 'area' ? _locationHole() : _requestBloodHole();
    if (hole == null) return;
    _spotlightHole = hole;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    if (kind == 'request') {
      _requestSpotlightDone = true;
      _areaStorage.write(key: 'spotlight_request_done', value: '1');
    } else {
      _areaSpotlightDone = true;
      _areaStorage.write(key: 'spotlight_area_done', value: '1');
    } 
    _guestSpotlight = OverlayEntry(
      builder: (overlayContext) => _GuestSpotlightOverlay(
        hole: _spotlightHole ?? hole,
        isAr: isAr,
        hint: kind == 'area'
            ? (isAr
                  ? 'اختار منطقتك الأول عشان تشوف طلبات الدم القريبة منك'
                  : 'Select your area first to see blood requests near you')
            : (isAr
                  ? 'لو محتاج دم، دوس هنا واطلب على طول'
                  : 'Need blood? Tap here to request it right away'),
        onHoleTap: () async {
          _removeGuestSpotlight();
          if (kind == 'request') {
            if (mounted) context.push('/blood-request');
            return;
          }
          final chosen = await _chooseLocation();
          if (mounted && chosen == null) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _maybeShowGuestSpotlight(),
            );
          }
        },
        onSkip: () {
          if (kind == 'area') _spotlightDismissed = true;
          _removeGuestSpotlight();
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _maybeShowGuestSpotlight(),
          );
        },
      ),
    );
    Overlay.of(context).insert(_guestSpotlight!);
  }

  /// Opens the area bottom sheet; returns the chosen governorate id, or
  /// null when the sheet is dismissed without choosing.
  Future<String?> _chooseLocation() {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EgyptLocationFields(
              onChanged: (governorate, district) async {
                if (governorate == null || district == null) return;
                final lang = Localizations.localeOf(context).languageCode;
                setState(() {
                  _chosenGovernorateId = governorate.id;
                  _chosenGovernorateName = governorate.name(lang);
                  _chosenDistrictName = district.name(lang);
                });
                Navigator.pop(sheetContext, governorate.id);
                // The chosen area applies to the whole app, not just the
                // map: filter the home feed by it right away.
                _applyQuery(governorateId: governorate.id);
                // Persist on-device so a guest keeps their area across
                // app restarts (backend profile edits are registered-only).
                _areaStorage.write(
                  key: 'area_governorate_id',
                  value: governorate.id,
                );
                _areaStorage.write(
                  key: 'area_governorate_name',
                  value: governorate.name(lang),
                );
                _areaStorage.write(
                  key: 'area_district_name',
                  value: district.name(lang),
                );
                // Guests cannot save an area to their profile; the local
                // choice above is enough for the map and the nearby count.
                final isGuest =
                    context.read<AuthCubit>().state.user?.isGuest ?? false;
                if (isGuest) return;
                await context.read<ProfileCubit>().update(
                  ProfileUpdate(
                    governorateId: governorate.id,
                    districtId: district.id,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final filterLabels = [
      t.filterAll,
      t.urgentLabel,
      t.filterMyBlood,
      t.filterNearby,
    ];
    final profile = context.watch<ProfileCubit>().state.profile;
    context.watch<AuthCubit>();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _maybeShowGuestSpotlight(),
    );
    final feed = context.watch<FeedCubit>().state;
    // Drop the session area pick only on sign-out. (Clearing it whenever
    // the feed filter resets wiped the area while All Requests, which
    // loads unfiltered, sat on top of Home.)
    final authUser = context.watch<AuthCubit>().state.user;
    final authKey = authUser == null
        ? null
        : '${authUser.isGuest}:${authUser.id}';
    // A different user (each guest login is a brand-new guest account) or
    // a sign-out: wipe the previous user's area pick and spotlight flags,
    // so the new session starts clean like a first time.
    if (_lastAuthKey != null && authKey != _lastAuthKey) {
      _sessionGeneration++;
      _requestSpotlightDone = false;
      _areaSpotlightDone = false;
      _spotlightDismissed = false;
      _chosenGovernorateId = null;
      _chosenGovernorateName = null;
      _chosenDistrictName = null;
      _areaStorage.delete(key: 'area_governorate_id');
      _areaStorage.delete(key: 'area_governorate_name');
      _areaStorage.delete(key: 'area_district_name');
      _areaStorage.delete(key: 'spotlight_area_done');
      _areaStorage.delete(key: 'spotlight_request_done');
    } 
    _lastAuthKey = authKey;
    final lang = Localizations.localeOf(context).languageCode;
    final unread = profile?.unreadNotifications ?? 0;

    final districtText = profile?.district?.of(lang);
    final governorateText = profile?.governorate?.of(lang);
    final locationParts = <String>[
      if (districtText != null && districtText.isNotEmpty) districtText,
      if (governorateText != null && governorateText.isNotEmpty)
        governorateText,
    ];
    final chosenParts = <String>[
      if (_chosenDistrictName != null) _chosenDistrictName!,
      if (_chosenGovernorateName != null) _chosenGovernorateName!,
    ];
    final locationLabel = locationParts.isNotEmpty
        ? locationParts.join('، ')
        : (chosenParts.isNotEmpty
              ? chosenParts.join('، ')
              : (lang == 'ar' ? 'اختر منطقتك' : 'Select your area'));

    final urgentMap = <int, BloodRequest>{};
    if (feed.query.filter == RequestFilter.all) {
      for (final request in feed.requests) {
        if (request.urgency == Urgency.critical &&
            request.status == RequestStatus.open) {
          urgentMap[request.id] = request;
        }
      }
    }
    final urgentRequests = urgentMap.values
        .where(
          (r) => matchesHomeSearch(
            r,
            query: _searchQuery,
            bloodType: _selectedBloodType,
            lang: lang,
          ),
        )
        .toList();
    final urgentIds = urgentRequests.map((r) => r.id).toSet();
    var list = feed.requests
        .where((r) => !urgentIds.contains(r.id))
        .where(
          (r) => matchesHomeSearch(
            r,
            query: _searchQuery,
            bloodType: _selectedBloodType,
            lang: lang,
          ),
        )
        .toList();
    if (_sortByDistance && _position != null) {
      // Stable: requests without a hospital pin keep their order, at the end.
      final indexed = [for (var i = 0; i < list.length; i++) (i, list[i])];
      indexed.sort((a, b) {
        final da = _distanceTo(a.$2), db = _distanceTo(b.$2);
        if (da == null && db == null) return a.$1.compareTo(b.$1);
        if (da == null) return 1;
        if (db == null) return -1;
        final c = da.compareTo(db);
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
      list = [for (final e in indexed) e.$2];
    }
    final allVisibleRequests = [...urgentRequests, ...list];
    final userGovId =
        profile?.governorateId ??
        _chosenGovernorateId ??
        feed.query.governorateId;
    // No governorate chosen: there is no "near you" count to show. Counting
    // every visible request here claimed they were all in the user's area.
    final nearbyCount = (userGovId != null && userGovId.isNotEmpty)
        ? allVisibleRequests.where((r) => r.governorateId == userGovId).length
        : null;

    // The greeting and search stay pinned at the top; the filter chips scroll
    // with the feed, and the pinned part slides away when scrolling down.
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Column(
        children: [
          HomeTopHeader(
            locationKey: _locationRowKey,
            locationLabel: locationLabel,
            unreadNotifications: unread,
            onLocationTap: _chooseLocation,
            onNotificationsTap: () => context.go('/notifications'),
          ),
          const SizedBox(height: 14),
          HomeSearchBar(
            controller: _searchController,
            onChanged: _onSearchChanged,
            onFilterTap: () => _openFilterSheet(feed, filterLabels),
            hasActiveFilter: feed.query.hasFilters || _sortByDistance,
          ),
        ],
      ),
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 512),
        child: Column(
          children: [
            AnimatedBuilder(
              animation: _headerReveal,
              builder: (context, child) {
                final t = _headerReveal.value.clamp(0.0, 1.0);
                return IgnorePointer(
                  ignoring: t < 0.1,
                  child: ClipRect(
                    child: Align(
                      alignment: AlignmentDirectional.bottomStart,
                      heightFactor: t,
                      child: Transform.translate(
                        offset: Offset(0, (1 - t) * -18),
                        child: Opacity(
                          opacity: Curves.easeOut.transform(t),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                );
              },
              child: header,
            ),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.axis == Axis.vertical) {
                    if (_headerHidden &&
                        n is ScrollEndNotification &&
                        n.metrics.pixels <= 8) {
                      _setHeaderHidden(false);
                    }
                    if (n.metrics.extentAfter < 300) {
                      final f = context.read<FeedCubit>();
                      if (f.state.loadMoreFailure == null) f.loadMore();
                    }
                  }
                  return false;
                },
                child: RefreshIndicator(
                  color: AppColors.red,
                  onRefresh: () async {
                    context.read<ProfileCubit>().load();
                    Future<void> tickerRefresh = Future.value();
                    try {
                      tickerRefresh = context.read<DonorTickerCubit>().load();
                    } catch (_) {}
                    await Future.wait([
                      context.read<FeedCubit>().load(),
                      tickerRefresh,
                    ]);
                  },
                  child: ListView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(top: 6, bottom: 24),
                    children:
                        <Widget>[
                              BloodTypeChipsRow(
                                selectedBloodType: _selectedBloodType,
                                onSelected: (bt) {
                                  setState(() => _selectedBloodType = bt);
                                  _applyQuery(
                                    bloodType: bt,
                                    clearBloodType: bt == null,
                                  );
                                },
                              ),
                              const SizedBox(height: 14),
                              if (profile != null) ...[
                                DonationReadinessCard(
                                  isAvailable: profile.isAvailable,
                                  bloodType: profile.bloodType,
                                  loading: _updatingAvailability,
                                  onChanged: _setAvailability,
                                  lastDonationAt: profile.lastDonationAt,
                                ),
                                const SizedBox(height: 16),
                              ],
                              HomeQuickActionsRow(
                                requestBloodKey: _requestBloodKey,
                                onRequestBlood: () =>
                                    context.push('/blood-request'),
                                onDonate: () => context.push('/donations'),
                                onHospitals: () => context.push('/hospitals'),
                                onPosts: () => context.push('/new-post'),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    lang == 'ar'
                                        ? 'طلبات عاجلة'
                                        : 'Urgent requests',
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w600,
                                      color: homeDark,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        context.push('/all-requests'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: homeCrimson,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      lang == 'ar' ? 'عرض الكل' : 'See all',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (urgentRequests.isNotEmpty) ...[
                                LayoutBuilder(
                                  key: const Key('urgent-edge-to-edge'),
                                  builder: (context, constraints) =>
                                      NotificationListener<ScrollNotification>(
                                        onNotification: (notification) {
                                          if (notification.metrics.axis ==
                                              Axis.horizontal) {
                                            final step =
                                                (constraints.maxWidth - 32) *
                                                    0.94 +
                                                10;
                                            _urgentIndex.value =
                                                (notification.metrics.pixels /
                                                        step)
                                                    .round()
                                                    .clamp(
                                                      0,
                                                      urgentRequests.length - 1,
                                                    );
                                          }
                                          return false;
                                        },
                                        child: SingleChildScrollView(
                                          key: const Key(
                                            'urgent-requests-scroll',
                                          ),
                                          scrollDirection: Axis.horizontal,
                                          padding:
                                              const EdgeInsetsDirectional.only(
                                                start: 16,
                                                end: 16,
                                              ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              for (final urgent
                                                  in urgentRequests)
                                                Padding(
                                                  padding:
                                                      EdgeInsetsDirectional.only(
                                                        end:
                                                            urgentRequests
                                                                        .length >
                                                                    1 &&
                                                                urgent.id !=
                                                                    urgentRequests
                                                                        .last
                                                                        .id
                                                            ? 10
                                                            : 0,
                                                      ),
                                                  child: FadeSlideIn(
                                                    key: ValueKey(
                                                      'urgent-${urgent.id}',
                                                    ),
                                                    index: urgentRequests
                                                        .indexOf(urgent),
                                                    child: SizedBox(
                                                      width:
                                                          (constraints
                                                                  .maxWidth -
                                                              32) *
                                                          (urgentRequests
                                                                      .length >
                                                                  1
                                                              ? 0.94
                                                              : 1),
                                                      child: UrgentRequestCard(
                                                        request: urgent,
                                                        canDonate:
                                                            profile
                                                                ?.isAvailable ??
                                                            true,
                                                        distanceKm:
                                                            _position != null
                                                            ? _distanceTo(
                                                                urgent,
                                                              )
                                                            : null,
                                                        onDonate: () =>
                                                            _donate(urgent),
                                                        onCall: () =>
                                                            _callOrDonate(
                                                              urgent,
                                                            ),
                                                        onShare: () =>
                                                            _share(urgent),
                                                        onViewMine: () =>
                                                            context.go(
                                                              '/requests',
                                                            ),
                                                        onReport: urgent.isMine
                                                            ? null
                                                            : () => _report(
                                                                ReportTarget
                                                                    .request,
                                                                urgent.id,
                                                              ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                ),
                                if (urgentRequests.length > 1)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: ValueListenableBuilder<int>(
                                      valueListenable: _urgentIndex,
                                      builder: (context, selected, _) => Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          for (
                                            var i = 0;
                                            i < urgentRequests.length;
                                            i++
                                          )
                                            AnimatedContainer(
                                              key: Key('urgent-dot-$i'),
                                              duration: const Duration(
                                                milliseconds: 180,
                                              ),
                                              width:
                                                  i ==
                                                      selected.clamp(
                                                        0,
                                                        urgentRequests.length -
                                                            1,
                                                      )
                                                  ? 16
                                                  : 6,
                                              height: 6,
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color:
                                                    i ==
                                                        selected.clamp(
                                                          0,
                                                          urgentRequests
                                                                  .length -
                                                              1,
                                                        )
                                                    ? homeCrimson
                                                    : AppColors.border,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 12),
                              ],
                              if (feed.status == FeedStatus.loading &&
                                  feed.requests.isEmpty &&
                                  feed.posts.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 6),
                                  child: HomeFeedSkeleton(),
                                )
                              else if (feed.status == FeedStatus.failure)
                                _message(
                                  failureMessage(t, feed.failure!),
                                  action: TextButton(
                                    onPressed: () =>
                                        context.read<FeedCubit>().load(),
                                    child: Text(t.retry),
                                  ),
                                )
                              else ...[
                                if (list.isEmpty && urgentRequests.isEmpty)
                                  _emptyState(t, feed.query.filter, profile),
                                for (var i = 0; i < list.length; i++) ...[
                                  FadeSlideIn(
                                    key: ValueKey('request-${list[i].id}'),
                                    index: i,
                                    child: CompactRequestCard(
                                      request: list[i],
                                      canDonate: profile?.isAvailable ?? true,
                                      distanceKm: _position != null
                                          ? _distanceTo(list[i])
                                          : null,
                                      onDonate: () => _donate(list[i]),
                                      onShare: () => _share(list[i]),
                                      onReport: () => _report(
                                        ReportTarget.request,
                                        list[i].id,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                const SizedBox(height: 6),
                                NearbyMapPreviewSection(
                                  nearbyCount: nearbyCount,
                                  governorateName:
                                      governorateText ??
                                      _chosenGovernorateName,
                                  loading: _locating,
                                  onOpenMap: () =>
                                      _openNearbyMap(allVisibleRequests),
                                ),
                                const SizedBox(height: 16),
                                if (feed.query.filter == RequestFilter.all &&
                                    _searchQuery.trim().isEmpty &&
                                    _selectedBloodType == null)
                                  for (
                                    var i = 0;
                                    i < feed.posts.length;
                                    i++
                                  ) ...[
                                    FadeSlideIn(
                                      key: ValueKey('post-${feed.posts[i].id}'),
                                      index: i,
                                      child: CommunityPostCard(
                                        post: feed.posts[i],
                                        onReact: (r) => context
                                            .read<FeedCubit>()
                                            .react(feed.posts[i].id, r),
                                        onReport: () => _report(
                                          ReportTarget.post,
                                          feed.posts[i].id,
                                        ),
                                        onDelete: () async {
                                          if (await context
                                                  .read<FeedCubit>()
                                                  .deletePost(
                                                    feed.posts[i].id,
                                                  ) &&
                                              mounted) {
                                            _snack(t.postDeleted);
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                                if (feed.loadMoreFailure != null)
                                  _message(
                                    t.loadMoreFailed,
                                    action: TextButton(
                                      key: const Key('load-more-retry'),
                                      onPressed: () =>
                                          context.read<FeedCubit>().loadMore(),
                                      child: Text(t.retry),
                                    ),
                                  )
                                else if (feed.loadingMore)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 4),
                                    child: RequestCardSkeleton(),
                                  )
                                else if (feed.hasMore &&
                                    (feed.query.filter == RequestFilter.all ||
                                        feed.requestsNext != null))
                                  Center(
                                    child: TextButton(
                                      key: const Key('load-more'),
                                      onPressed: () =>
                                          context.read<FeedCubit>().loadMore(),
                                      child: Text(t.loadMore),
                                    ),
                                  ),
                              ],
                            ]
                            .map(
                              (child) =>
                                  child.key == const Key('urgent-edge-to-edge')
                                  ? child
                                  : Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: child,
                                    ),
                            )
                            .toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Empty list: say why and offer the next step instead of a dead end.
  Widget _emptyState(
    AppLocalizations t,
    RequestFilter filter,
    UserProfile? profile,
  ) {
    final feedCubit = context.read<FeedCubit>();
    final query = feedCubit.state.query;
    final lang = Localizations.localeOf(context).languageCode;
    final governorateName =
        profile?.governorate?.of(lang) ?? _chosenGovernorateName;
    // Home is filtered by the chosen governorate: say so when it is empty,
    // and offer All Requests (every governorate) as the way out.
    if (_areaGovernorateId() != null &&
        (query.search?.trim().isEmpty ?? true) &&
        query.bloodType == null &&
        query.urgency == null) {
      return _message(
        lang == 'ar'
            ? 'لا يوجد حاليًا طلبات دم في محافظة ${governorateName ?? ''}'
                  .trim()
            : 'No blood requests in ${governorateName ?? 'your governorate'} right now',
        action: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            TextButton(
              key: const Key('empty-all-governorates'),
              onPressed: () => context.push('/all-requests'),
              child: Text(t.showAllRequests),
            ),
            TextButton(
              key: const Key('empty-change-area'),
              onPressed: _chooseLocation,
              child: Text(t.changeMyArea),
            ),
          ],
        ),
      );
    }
    if (filter == RequestFilter.all) {
      return _message(
        t.noRequestsYet,
        action: TextButton(
          key: const Key('empty-refresh'),
          onPressed: () => feedCubit.load(),
          child: Text(t.noRequestsRefresh),
        ),
      );
    }
    final needsArea =
        filter == RequestFilter.nearby &&
        profile?.governorate == null &&
        _areaGovernorateId() == null;
    return _message(
      needsArea ? t.nearbyNeedsArea : t.noRequestsFiltered,
      action: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          if (needsArea || filter == RequestFilter.nearby)
            TextButton(
              key: const Key('empty-change-area'),
              onPressed: _chooseLocation,
              child: Text(t.changeMyArea),
            ),
          TextButton(
            key: const Key('empty-show-all'),
            onPressed: () => feedCubit.load(
              FeedQuery(
                governorateId: feedCubit.state.query.governorateId,
                districtId: feedCubit.state.query.districtId,
              ),
            ),
            child: Text(t.showAllRequests),
          ),
        ],
      ),
    );
  }

  Widget _message(String text, {Widget? action}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        ?action,
      ],
    ),
  );
}

/// Dims the whole screen except a rounded hole around [hole].
class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter(this.hole, {this.dimAlpha = 0.72});

  final Rect hole;
  final double dimAlpha;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(hole, const Radius.circular(14)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: dimAlpha),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(hole, const Radius.circular(14)),
      Paint()
        ..color = Colors.white.withValues(
          alpha: (dimAlpha / 0.72).clamp(0.0, 1.0),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter oldDelegate) =>
      oldDelegate.hole != hole || oldDelegate.dimAlpha != dimAlpha;
}

/// Animated guest spotlight: the dim fades in while the hole grows onto
/// the location row, then the hint slides up under it.
class _GuestSpotlightOverlay extends StatefulWidget {
  const _GuestSpotlightOverlay({
    required this.hole,
    required this.isAr,
    required this.hint,
    required this.onHoleTap,
    required this.onSkip,
  });

  final Rect hole;
  final bool isAr;
  final String hint;
  final VoidCallback onHoleTap;
  final VoidCallback onSkip;

  @override
  State<_GuestSpotlightOverlay> createState() => _GuestSpotlightOverlayState();
}

class _GuestSpotlightOverlayState extends State<_GuestSpotlightOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final dimT = Curves.easeOut.transform(
          (_controller.value / 0.7).clamp(0.0, 1.0),
        );
        final holeT = Curves.easeOutBack.transform(
          ((_controller.value - 0.15) / 0.85).clamp(0.0, 1.0),
        );
        final hintT = Curves.easeOut.transform(
          ((_controller.value - 0.45) / 0.55).clamp(0.0, 1.0),
        );
        final hole = Rect.lerp(
          widget.hole.deflate(14),
          widget.hole,
          holeT.clamp(0.0, 1.15),
        )!;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  // Generous hit area around the highlighted row.
                  if (widget.hole.inflate(28).contains(
                    details.globalPosition,
                  )) {
                    widget.onHoleTap();
                  }
                },
                child: CustomPaint(
                  painter: _SpotlightPainter(hole, dimAlpha: 0.72 * dimT),
                ),
              ),
            ),
            Positioned(
              top: widget.hole.bottom + 14 + (1 - hintT) * 16,
              left: 24,
              right: 24,
              child: Opacity(
                opacity: hintT,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.hint,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: widget.onSkip,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 7,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        widget.isAr ? 'تخطي' : 'Skip',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
