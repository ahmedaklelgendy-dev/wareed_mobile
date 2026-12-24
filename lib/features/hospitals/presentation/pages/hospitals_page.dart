import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/network/locations_api.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/egypt_locations.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/maps_launcher.dart';
import '../../../../core/utils/request_text.dart';
import '../../../../core/utils/share_service.dart';
import '../../../../core/widgets/animated_reveal.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../blood_request/domain/entities/blood_request.dart';
import '../../../home_feed/presentation/cubit/feed_cubit.dart';
import '../../../home_feed/presentation/widgets/feed_cards.dart';
import '../../../home_feed/presentation/widgets/home_redesign_widgets.dart';
import '../../../home_feed/presentation/widgets/pledge_sheet.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../domain/entities/hospital.dart';
import '../cubit/hospital_list_cubit.dart';
import '../widgets/osm_credit.dart';

/// Full-screen Hospitals directory with Governorate + District/Center filters
/// and active blood-request case counts under each hospital.
class HospitalsPage extends StatefulWidget {
  const HospitalsPage({super.key});

  @override
  State<HospitalsPage> createState() => _HospitalsPageState();
}

class _HospitalsPageState extends State<HospitalsPage> {
  late final LocationsApi _locations;
  late Future<List<EgyptLocation>> _governoratesFuture;
  List<EgyptLocation> _districts = const [];
  bool _loadingDistricts = false;

  String? _selectedGovId;
  String? _selectedGovName;
  String? _selectedDistrictId;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _donating = false;

  @override
  void initState() {
    super.initState();
    _locations = getIt<LocationsApi>();
    _governoratesFuture = _locations.governorates();

    final profile = context.read<ProfileCubit>().state.profile;
    final initialGovId = profile?.governorateId;
    if (initialGovId != null && initialGovId.isNotEmpty) {
      _selectedGovId = initialGovId;
      context.read<HospitalListCubit>().load(initialGovId);
      _loadDistricts(initialGovId);
    } else {
      // Auto-select first governorate once loaded if user hasn't set one.
      _governoratesFuture.then((govs) {
        if (!mounted || _selectedGovId != null || govs.isEmpty) return;
        _selectGovernorate(govs.first);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDistricts(String govId) async {
    setState(() {
      _loadingDistricts = true;
      _districts = const [];
      _selectedDistrictId = null;
    });
    try {
      final list = await _locations.districts(govId);
      if (!mounted || _selectedGovId != govId) return;
      setState(() {
        _districts = list;
        _loadingDistricts = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingDistricts = false);
    }
  }

  void _selectGovernorate(EgyptLocation gov) {
    final lang = Localizations.localeOf(context).languageCode;
    setState(() {
      _selectedGovId = gov.id;
      _selectedGovName = gov.name(lang);
      _selectedDistrictId = null;
    });
    context.read<HospitalListCubit>().load(gov.id);
    _loadDistricts(gov.id);
  }

  Future<void> _pickGovernorate(List<EgyptLocation> govs) async {
    final lang = Localizations.localeOf(context).languageCode;
    final picked = await showModalBottomSheet<EgyptLocation>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.85,
        builder: (_, controller) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  lang == 'ar' ? 'اختر المحافظة' : 'Select governorate',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: homeDark,
                  ),
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFEAE6E2)),
            Expanded(
              child: ListView.separated(
                controller: controller,
                itemCount: govs.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: Color(0xFFF1EEEA)),
                itemBuilder: (_, i) {
                  final g = govs[i];
                  final selected = g.id == _selectedGovId;
                  return ListTile(
                    title: Text(
                      g.name(lang),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: selected ? homeCrimson : homeDark,
                      ),
                    ),
                    trailing: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: homeCrimson,
                            size: 20,
                          )
                        : null,
                    onTap: () => Navigator.pop(sheetContext, g),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      _selectGovernorate(picked);
    }
  }

  List<BloodRequest> _requestsFor(
    Hospital hospital,
    List<BloodRequest> openRequests,
  ) {
    final normName = hospital.name.trim().toLowerCase();
    return openRequests.where((r) {
      if (r.status != RequestStatus.open) return false;
      if (r.hospitalId != null && r.hospitalId == hospital.id) return true;
      return r.hospitalName.trim().toLowerCase() == normName;
    }).toList();
  }

  /// Resolves active blood-request cases count for [hospital]:
  /// uses backend's [Hospital.activeCasesCount] when available, otherwise falls
  /// back to counting open requests currently loaded in [FeedCubit].
  int _casesCountFor(Hospital hospital, List<BloodRequest> openRequests) {
    if (hospital.activeCasesCount != null) return hospital.activeCasesCount!;
    return _requestsFor(hospital, openRequests).length;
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
    // no phone to dial, so re-check the card's gating (see Home).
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
        if (f != null) {
          _snack(failureMessage(AppLocalizations.of(context)!, f));
        }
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

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openHospitalCasesSheet(Hospital hospital, String? districtName) {
    final lang = Localizations.localeOf(context).languageCode;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (_, scrollController) {
          final feedState = sheetContext.watch<FeedCubit>().state;
          final profile = sheetContext.watch<ProfileCubit>().state.profile;
          final allMap = <int, BloodRequest>{};
          for (final r in feedState.requests) {
            allMap[r.id] = r;
          }
          final cases = _requestsFor(hospital, allMap.values.toList());

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: homeBlushBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.local_hospital_outlined,
                        color: homeCrimson,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hospital.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: homeDark,
                            ),
                          ),
                          if (districtName != null && districtName.isNotEmpty)
                            Text(
                              districtName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: lang == 'ar' ? 'افتح على الخريطة' : 'Open Maps',
                      onPressed: () {
                        getIt<MapsLauncher>().openCoordinates(
                          hospital.latitude,
                          hospital.longitude,
                        );
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                          side: const BorderSide(
                            color: Color(0xFFEAE6E2),
                            width: 0.7,
                          ),
                        ),
                      ),
                      icon: const Icon(
                        Icons.directions_outlined,
                        color: homeDark,
                        size: 19,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFEAE6E2)),
              Expanded(
                child: cases.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            lang == 'ar'
                                ? 'لا توجد حالات نشطة في هذه المستشفى حالياً.'
                                : 'No active cases at this hospital right now.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                        itemCount: cases.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final r = cases[i];
                          return UrgentRequestCard(
                            request: r,
                            canDonate: profile?.isAvailable ?? true,
                            onDonate: () => _donate(r),
                            onCall: () => _callOrDonate(r),
                            onShare: () => _share(r),
                            onViewMine: () {
                              Navigator.pop(sheetContext);
                              context.go('/requests');
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _casesLabel(int count, String lang) {
    if (lang == 'ar') {
      if (count == 0) return 'لا توجد حالات نشطة حالياً';
      if (count == 1) return 'حالة واحدة نشطة';
      if (count == 2) return 'حالتان نشطتان';
      if (count <= 10) return '$count حالات نشطة';
      return '$count حالة نشطة';
    }
    if (count == 0) return 'No active cases';
    if (count == 1) return '1 active case';
    return '$count active cases';
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final profile = context.watch<ProfileCubit>().state.profile;
    final hospitalState = context.watch<HospitalListCubit>().state;
    final feedState = context.watch<FeedCubit>().state;

    final openRequestsMap = <int, BloodRequest>{};
    for (final r in feedState.requests) {
      openRequestsMap[r.id] = r;
    }
    final openRequests = openRequestsMap.values.toList();

    final districtMap = {for (final d in _districts) d.id: d.name(lang)};
    final q = _searchQuery.trim().toLowerCase();
    final filtered = hospitalState.hospitals.where((h) {
      if (_selectedDistrictId != null && h.districtId != _selectedDistrictId) {
        return false;
      }
      if (q.isEmpty) return true;
      final dName = h.districtId != null
          ? (districtMap[h.districtId] ?? '')
          : '';
      return h.name.toLowerCase().contains(q) ||
          dName.toLowerCase().contains(q);
    }).toList();

    // Sort hospitals with active cases first, then alphabetically.
    filtered.sort((a, b) {
      final ca = _casesCountFor(a, openRequests);
      final cb = _casesCountFor(b, openRequests);
      if (ca != cb) return cb.compareTo(ca);
      return a.name.compareTo(b.name);
    });

    final hasOsm = filtered.any((h) => h.creditsOpenStreetMap);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(title: lang == 'ar' ? 'المستشفيات' : 'Hospitals'),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 512),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Governorate picker + Search row
                    FutureBuilder<List<EgyptLocation>>(
                      future: _governoratesFuture,
                      builder: (context, snapshot) {
                        final govs = snapshot.data ?? const <EgyptLocation>[];
                        final currentGovName =
                            _selectedGovName ??
                            govs
                                .where((g) => g.id == _selectedGovId)
                                .map((g) => g.name(lang))
                                .firstOrNull ??
                            profile?.governorate?.of(lang) ??
                            (lang == 'ar'
                                ? 'اختر المحافظة'
                                : 'Select governorate');

                        return InkWell(
                          onTap: govs.isEmpty
                              ? null
                              : () => _pickGovernorate(govs),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFEAE6E2),
                                width: 0.7,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  color: homeCrimson,
                                  size: 19,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        lang == 'ar'
                                            ? 'المحافظة'
                                            : 'Governorate',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.muted,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                      Text(
                                        currentGovName,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: homeDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.muted,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    // Search input
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: homeSoftBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: homeDark,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: lang == 'ar'
                              ? 'ابحث باسم المستشفى أو المركز...'
                              : 'Search hospital or district...',
                          hintStyle: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                            fontWeight: FontWeight.w400,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.muted,
                            size: 20,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.muted,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    // District / Center horizontal chips
                    if (_loadingDistricts)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Shimmer(
                          child: Row(
                            children: const [
                              ShimmerBox(width: 84, height: 30, radius: 999),
                              SizedBox(width: 8),
                              ShimmerBox(width: 72, height: 30, radius: 999),
                              SizedBox(width: 8),
                              ShimmerBox(width: 90, height: 30, radius: 999),
                            ],
                          ),
                        ),
                      )
                    else if (_districts.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 34,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _districtChip(
                              label: lang == 'ar' ? 'كل المراكز' : 'All areas',
                              selected: _selectedDistrictId == null,
                              onTap: () =>
                                  setState(() => _selectedDistrictId = null),
                            ),
                            for (final d in _districts) ...[
                              const SizedBox(width: 8),
                              _districtChip(
                                label: d.name(lang),
                                selected: _selectedDistrictId == d.id,
                                onTap: () => setState(
                                  () => _selectedDistrictId =
                                      _selectedDistrictId == d.id ? null : d.id,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: _buildBody(
                  context,
                  hospitalState,
                  filtered,
                  districtMap,
                  openRequests,
                  hasOsm,
                  lang,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _districtChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(999),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? homeDark : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected ? homeDark : const Color(0xFFEAE6E2),
          width: 0.7,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          color: selected ? Colors.white : homeDark,
        ),
      ),
    ),
  );

  Widget _buildBody(
    BuildContext context,
    HospitalListState state,
    List<Hospital> filtered,
    Map<String, String> districtMap,
    List<BloodRequest> openRequests,
    bool hasOsm,
    String lang,
  ) {
    if (state.status == HospitalListStatus.loading) {
      return ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: 5,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => const HospitalRowSkeleton(),
      );
    }
    if (state.status == HospitalListStatus.failure) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              lang == 'ar'
                  ? 'تعذر تحميل المستشفيات حالياً'
                  : 'Failed to load hospitals',
              style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                if (_selectedGovId != null) {
                  context.read<HospitalListCubit>().load(_selectedGovId);
                }
              },
              child: Text(lang == 'ar' ? 'إعادة المحاولة' : 'Retry'),
            ),
          ],
        ),
      );
    }
    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            lang == 'ar'
                ? 'لا توجد مستشفيات مطابقة للفلتر الحالي.'
                : 'No hospitals match the selected filter.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: () async {
        if (_selectedGovId != null) {
          await context.read<HospitalListCubit>().load(_selectedGovId);
        }
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: filtered.length + (hasOsm ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (hasOsm && index == filtered.length) {
            return const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Center(child: OsmCredit()),
            );
          }
          final h = filtered[index];
          final cases = _casesCountFor(h, openRequests);
          final districtName = h.districtId != null
              ? districtMap[h.districtId]
              : null;

          return FadeSlideIn(
            key: ValueKey('hospital-${h.id}'),
            index: index,
            child: InkWell(
              onTap: cases > 0
                  ? () => _openHospitalCasesSheet(h, districtName)
                  : () => _snack(
                      lang == 'ar'
                          ? 'لا توجد حالات نشطة في هذه المستشفى حالياً'
                          : 'No active cases at this hospital right now',
                    ),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFEAE6E2),
                    width: 0.7,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: homeBlushBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.local_hospital_outlined,
                        color: homeCrimson,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  h.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: homeDark,
                                  ),
                                ),
                              ),
                              if (h.isVerified) ...[
                                const SizedBox(width: 5),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 15,
                                  color: AppColors.info,
                                ),
                              ],
                            ],
                          ),
                          if (districtName != null &&
                              districtName.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              districtName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: cases > 0 ? homeBlushBg : homeSoftBg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _casesLabel(cases, lang),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: cases > 0
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: cases > 0
                                        ? homeCrimson
                                        : AppColors.muted,
                                  ),
                                ),
                              ),
                              if (cases > 0) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: homeCrimson,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: lang == 'ar'
                          ? 'افتح على الخريطة'
                          : 'Open in Maps',
                      onPressed: () {
                        getIt<MapsLauncher>().openCoordinates(
                          h.latitude,
                          h.longitude,
                        );
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: homeSoftBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      icon: const Icon(
                        Icons.directions_outlined,
                        color: homeDark,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
