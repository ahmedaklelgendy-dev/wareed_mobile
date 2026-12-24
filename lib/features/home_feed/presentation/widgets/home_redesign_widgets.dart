import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_icons.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/maps_launcher.dart';
import '../../../../core/widgets/animated_reveal.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../core/widgets/skeletons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../blood_request/domain/entities/blood_request.dart';
import '../../../hospitals/presentation/cubit/hospital_list_cubit.dart';

const homeCrimson = Color(0xFFC40F2B);
const homeDark = Color(0xFF141111);
const homeSoftBg = Color(0xFFFFFFFF);
const homeBlushBg = Color(0xFFFCECEF);

/// Top greeting + tappable location row + circular notification bell.
class HomeTopHeader extends StatelessWidget {
  const HomeTopHeader({
    super.key,
    required this.locationLabel,
    required this.unreadNotifications,
    required this.onLocationTap,
    required this.onNotificationsTap,
    this.locationKey,
  });

  final String locationLabel;
  final int unreadNotifications;
  final VoidCallback onLocationTap;
  final VoidCallback onNotificationsTap;

  /// Lets the guest spotlight find the location row on screen.
  final Key? locationKey;

  String _greeting(String lang) => lang == 'ar' ? 'عنواني' : 'My address';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(lang),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 2),
              InkWell(
                key: locationKey,
                onTap: onLocationTap,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: homeCrimson,
                        size: 17,
                      ),
                      const SizedBox(width: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                          locationLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: homeDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: homeDark,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: t.notificationsTitle,
          child: InkWell(
            onTap: onNotificationsTap,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: homeSoftBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Badge(
                key: const Key('bell-badge'),
                isLabelVisible: unreadNotifications > 0,
                backgroundColor: homeCrimson,
                label: Text('$unreadNotifications'),
                child: const AppIcon(AppIcons.bell, color: homeDark, size: 21),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pill search bar + dark filter button.
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onFilterTap,
    this.hasActiveFilter = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilterTap;
  final bool hasActiveFilter;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final hint = lang == 'ar'
        ? 'دوّر بالفصيلة أو المستشفى'
        : 'Search by blood type or hospital';
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: homeSoftBg,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: const TextStyle(
                fontSize: 13.5,
                color: homeDark,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w500,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: homeDark,
                  size: 21,
                ),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.muted,
                        ),
                        onPressed: () {
                          controller.clear();
                          onChanged('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        InkWell(
          key: const Key('home-filter-btn'),
          onTap: onFilterTap,
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: homeDark,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.filter_list_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              if (hasActiveFilter)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: homeCrimson,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Horizontal blood-type filter pills (الكل, A+, B+, O+, AB+, O-, A-, B-, AB-).
class BloodTypeChipsRow extends StatelessWidget {
  const BloodTypeChipsRow({
    super.key,
    required this.selectedBloodType,
    required this.onSelected,
  });

  static const bloodTypes = ['A+', 'B+', 'O+', 'AB+', 'O-', 'A-', 'B-', 'AB-'];

  final String? selectedBloodType;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _chip(
            label: t.filterAll,
            selected: selectedBloodType == null,
            ltr: false,
            onTap: () => onSelected(null),
          ),
          for (final bt in bloodTypes) ...[
            const SizedBox(width: 8),
            _chip(
              label: bt,
              selected: selectedBloodType == bt,
              ltr: true,
              onTap: () => onSelected(selectedBloodType == bt ? null : bt),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required bool ltr,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(999),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? homeDark : homeSoftBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        textDirection: ltr ? TextDirection.ltr : null,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? Colors.white : homeDark,
        ),
      ),
    ),
  );
}

/// 4 quick-action icon tiles: اطلب دم، تبرّع، المستشفيات، طلباتي.
class HomeQuickActionsRow extends StatelessWidget {
  const HomeQuickActionsRow({
    super.key,
    required this.onRequestBlood,
    required this.onDonate,
    required this.onHospitals,
    required this.onPosts,
    this.requestBloodKey,
  });

  final VoidCallback onRequestBlood;
  final Key? requestBloodKey;
  final VoidCallback onDonate;
  final VoidCallback onHospitals;
  final VoidCallback onPosts;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _ActionTile(
          key: requestBloodKey,
          label: lang == 'ar' ? 'اطلب دم' : 'Request',
          primary: true,
          onTap: onRequestBlood,
          icon: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/branding/app_icon.png',
              width: 56,
              height: 56,
              fit: BoxFit.cover,
            ),
          ),
        ),
        _ActionTile(
          label: lang == 'ar' ? 'التبرعات' : 'Donations',
          onTap: onDonate,
          icon: const AppIcon(AppIcons.heart, color: homeDark, size: 23),
        ),
        _ActionTile(
          label: lang == 'ar' ? 'بوست' : 'Posts',
          onTap: onPosts,
          icon: const Icon(
            Icons.article_outlined,
            color: homeDark,
            size: 24,
          ),
        ),
        _ActionTile(
          label: lang == 'ar' ? 'المستشفيات' : 'Hospitals',
          onTap: onHospitals,
          icon: const Icon(
            Icons.local_hospital_outlined,
            color: homeDark,
            size: 24,
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final Widget icon;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: primary ? homeCrimson : homeSoftBg,
                borderRadius: BorderRadius.circular(16),
                border: primary
                    ? null
                    : Border.all(color: const Color(0xFFEBE7E2), width: 0.6),
                boxShadow: primary
                    ? [
                        BoxShadow(
                          color: homeCrimson.withValues(alpha: 0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              alignment: Alignment.center,
              child: icon,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: homeDark,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// "قريب منك" + stylized map card with crimson request pins & dark count pill.
class NearbyMapPreviewSection extends StatelessWidget {
  const NearbyMapPreviewSection({
    super.key,
    required this.nearbyCount,
    this.governorateName,
    required this.onOpenMap,
    this.loading = false,
  });

  /// Null when the user has not chosen a governorate yet.
  final int? nearbyCount;
  final String? governorateName;
  final VoidCallback onOpenMap;
  final bool loading;

  String _badgeLabel(String lang) {
    final count = nearbyCount;
    if (count == null) {
      return lang == 'ar' ? 'اختار منطقتك الأول' : 'Select your area first';
    }
    final areaAr = (governorateName != null && governorateName!.isNotEmpty)
        ? 'في $governorateName'
        : 'في محافظتك';
    final areaEn = (governorateName != null && governorateName!.isNotEmpty)
        ? 'in $governorateName'
        : 'in your governorate';
    if (lang == 'ar') {
      if (count == 0) return 'لا توجد طلبات $areaAr';
      if (count == 1) return 'طلب واحد $areaAr';
      if (count == 2) return 'طلبان $areaAr';
      if (count <= 10) return '$count طلبات $areaAr';
      return '$count طلب $areaAr';
    }
    if (count == 0) return 'No requests $areaEn';
    if (count == 1) return '1 request $areaEn';
    return '$count requests $areaEn';
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final title = lang == 'ar' ? 'قريب منك' : 'Near you';
    final action = lang == 'ar' ? 'افتح الخريطة' : 'Open map';
    final badgeText = _badgeLabel(lang);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
                color: homeDark,
              ),
            ),
            TextButton(
              onPressed: loading ? null : onOpenMap,
              style: TextButton.styleFrom(
                foregroundColor: homeCrimson,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                action,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: loading ? null : onOpenMap,
          borderRadius: BorderRadius.circular(16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 140,
              decoration: BoxDecoration(
                color: const Color(0xFFF2F0EC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEAE6E1), width: 0.7),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _StylizedMapPainter()),
                  ),
                  const _MapPin(leftFactor: 0.22, topFactor: 0.36),
                  const _MapPin(leftFactor: 0.50, topFactor: 0.22),
                  const _MapPin(leftFactor: 0.42, topFactor: 0.56),
                  const _MapPin(leftFactor: 0.72, topFactor: 0.52),
                  PositionedDirectional(
                    end: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: homeDark,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (loading) ...[
                            const SizedBox(
                              width: 12,
                              height: 12,
                              child: Shimmer(
                                baseColor: AppColors.shimmerOnDarkBase,
                                highlightColor:
                                    AppColors.shimmerOnDarkHighlight,
                                child: ShimmerBox(
                                  width: 12,
                                  height: 12,
                                  shape: BoxShape.circle,
                                  color: AppColors.shimmerOnDarkBase,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            badgeText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.leftFactor, required this.topFactor});
  final double leftFactor;
  final double topFactor;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment(leftFactor * 2 - 1, topFactor * 2 - 1),
    child: Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: homeCrimson.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: const Icon(
        Icons.location_on_rounded,
        color: homeCrimson,
        size: 28,
      ),
    ),
  );
}

class _StylizedMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final minorRoadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    // Diagonal main roads resembling a clean city map preview
    canvas.drawLine(
      Offset(0, size.height * 0.65),
      Offset(size.width, size.height * 0.40),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.28, 0),
      Offset(size.width * 0.40, size.height),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.68, 0),
      Offset(size.width * 0.86, size.height),
      minorRoadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.34, size.height * 0.52),
      Offset(size.width * 0.95, size.height * 0.88),
      minorRoadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Modal bottom sheet showing reviewed hospitals in the user's governorate.
void showHospitalsDirectorySheet(
  BuildContext context, {
  required String? governorateId,
  required String? governorateName,
}) {
  final lang = Localizations.localeOf(context).languageCode;
  final cubit = getIt<HospitalListCubit>()..load(governorateId);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => BlocProvider.value(
      value: cubit,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.85,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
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
                lang == 'ar'
                    ? 'المستشفيات${governorateName != null ? ' · $governorateName' : ''}'
                    : 'Hospitals${governorateName != null ? ' · $governorateName' : ''}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: homeDark,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: BlocBuilder<HospitalListCubit, HospitalListState>(
                  builder: (_, state) {
                    if (governorateId == null) {
                      return Center(
                        child: Text(
                          lang == 'ar'
                              ? 'اختر محافظتك أولاً لعرض المستشفيات القريبة.'
                              : 'Select your governorate first to view hospitals.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      );
                    }
                    if (state.status == HospitalListStatus.loading) {
                      return ListView.separated(
                        controller: scrollController,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 4,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, _) => const HospitalRowSkeleton(),
                      );
                    }
                    if (state.hospitals.isEmpty) {
                      return Center(
                        child: Text(
                          lang == 'ar'
                              ? 'لا توجد مستشفيات مسجلة في هذه المحافظة حالياً.'
                              : 'No hospitals listed for this governorate yet.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      );
                    }
                    return ListView.separated(
                      controller: scrollController,
                      itemCount: state.hospitals.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: AppColors.border),
                      itemBuilder: (_, i) {
                        final h = state.hospitals[i];
                        return FadeSlideIn(
                          key: ValueKey('sheet-hospital-${h.id}'),
                          index: i,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: homeBlushBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.local_hospital_rounded,
                                color: homeCrimson,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              h.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.directions_rounded,
                                color: homeCrimson,
                              ),
                              onPressed: () {
                                getIt<MapsLauncher>().openCoordinates(
                                  h.latitude,
                                  h.longitude,
                                );
                              },
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ).whenComplete(cubit.close);
}

/// Formats relative elapsed time since [lastDonationAt] for the dark donor card.
String formatLastDonationRelative(DateTime? lastDonationAt, String lang) {
  if (lastDonationAt == null) {
    return lang == 'ar'
        ? 'آخر تبرع: لم يُسجل بعد'
        : 'Last donation: Not recorded';
  }
  final days = DateTime.now().difference(lastDonationAt.toLocal()).inDays;
  if (lang == 'ar') {
    if (days <= 0) return 'آخر تبرع: اليوم';
    if (days < 30) return 'آخر تبرع: من $days يوم';
    final months = (days / 30).floor();
    if (months == 1) return 'آخر تبرع: من شهر';
    if (months == 2) return 'آخر تبرع: من شهرين';
    return 'آخر تبرع: من $months شهور';
  }
  if (days <= 0) return 'Last donation: Today';
  if (days < 30) return 'Last donation: $days days ago';
  final months = (days / 30).floor();
  return 'Last donation: $months mo ago';
}

/// Checks whether a [BloodRequest] matches a live search query and blood type filter.
bool matchesHomeSearch(
  BloodRequest r, {
  required String query,
  required String? bloodType,
  required String lang,
}) {
  if (bloodType != null &&
      r.bloodType.toUpperCase() != bloodType.toUpperCase()) {
    return false;
  }
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  final fields = [
    r.bloodType,
    r.hospitalName,
    r.governorate?.of(lang) ?? '',
    r.district?.of(lang) ?? '',
    r.notes ?? '',
  ];
  return fields.any((f) => f.toLowerCase().contains(q));
}
