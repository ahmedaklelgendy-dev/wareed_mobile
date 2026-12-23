import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/donations/data/models/recent_donor_ticker_item.dart';
import '../../features/donations/presentation/cubit/donor_ticker_cubit.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Horizontal auto-scrolling news ticker of distinct cards (blood donors,
/// money donations, and community posts) with manual horizontal scrolling.
class DonorNewsTickerBar extends StatefulWidget {
  const DonorNewsTickerBar({super.key});

  @override
  State<DonorNewsTickerBar> createState() => _DonorNewsTickerBarState();
}

class _DonorNewsTickerBarState extends State<DonorNewsTickerBar>
    with WidgetsBindingObserver {
  static const _scrollStepInterval = Duration(milliseconds: 30);
  static const _scrollStepPx = 0.85;
  static const _refreshInterval = Duration(minutes: 2);
  static const _resumeDelay = Duration(seconds: 2);

  final ScrollController _scrollController = ScrollController();
  Timer? _scrollTimer;
  Timer? _refreshTimer;
  Timer? _resumeTimer;
  bool _userInteracting = false;
  bool _appResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _cubitOrNull()?.load();
      _startTimers();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTimers();
    _resumeTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_appResumed == resumed) return;
    _appResumed = resumed;
    if (resumed) {
      _cubitOrNull()?.load();
      _startTimers();
    } else {
      _stopTimers();
    }
  }

  DonorTickerCubit? _cubitOrNull() {
    try {
      return context.read<DonorTickerCubit>();
    } catch (_) {
      return null;
    }
  }

  void _startTimers() {
    _stopTimers();
    if (!_appResumed) return;
    _scrollTimer = Timer.periodic(_scrollStepInterval, (_) {
      if (!mounted || _userInteracting || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.maxScrollExtent <= 0) return;
      _scrollController.jumpTo(position.pixels + _scrollStepPx);
    });
    _refreshTimer = Timer.periodic(_refreshInterval, (_) {
      if (!mounted) return;
      _cubitOrNull()?.load();
    });
  }

  void _stopTimers() {
    _scrollTimer?.cancel();
    _scrollTimer = null;
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  void _pauseForUser() {
    _resumeTimer?.cancel();
    _userInteracting = true;
  }

  void _scheduleResume() {
    _resumeTimer?.cancel();
    _resumeTimer = Timer(_resumeDelay, () {
      if (mounted) _userInteracting = false;
    });
  }

  void _openItem(BuildContext context, RecentDonorTickerItem item) {
    switch (item.kind) {
      case TickerItemKind.bloodDonation:
        context.go('/');
      case TickerItemKind.moneyDonation:
        context.push('/donations');
      case TickerItemKind.post:
        context.push('/posts');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubitOrNull();
    if (cubit == null) return const SizedBox.shrink();

    return BlocBuilder<DonorTickerCubit, DonorTickerState>(
      bloc: cubit,
      builder: (context, state) {
        if (!state.isVisible) return const SizedBox.shrink();

        final items = state.items;
        final isAr = Localizations.localeOf(context).languageCode == 'ar';

        return Material(
          color: AppColors.background,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: SizedBox(
              height: 54,
              child: Listener(
                onPointerDown: (_) => _pauseForUser(),
                onPointerUp: (_) => _scheduleResume(),
                onPointerCancel: (_) => _scheduleResume(),
                child: NotificationListener<UserScrollNotification>(
                  onNotification: (notification) {
                    if (notification.direction != ScrollDirection.idle) {
                      _pauseForUser();
                    } else {
                      _scheduleResume();
                    }
                    return false;
                  },
                  child: ListView.builder(
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemBuilder: (context, index) {
                      final item = items[index % items.length];
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: _TickerCard(
                          item: item,
                          isAr: isAr,
                          onTap: () => _openItem(context, item),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TickerCard extends StatelessWidget {
  const _TickerCard({
    required this.item,
    required this.isAr,
    required this.onTap,
  });

  final RecentDonorTickerItem item;
  final bool isAr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _CardVisualStyle.of(item.kind, isAr);
    final relativeTime = _formatRelativeTime(item.donatedAt, isAr);
    final headline = _headline(item, isAr);
    final subtitleParts = <String>[
      if (item.snippet != null && item.snippet!.isNotEmpty) item.snippet!,
      if (item.city != null && item.city!.isNotEmpty) item.city!,
      ?relativeTime,
    ];
    final subtitle = subtitleParts.join(' • ');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        constraints: const BoxConstraints(minWidth: 215, maxWidth: 300),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: style.border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            item.kind == TickerItemKind.bloodDonation
                ? ClipOval(
                    child: Image.asset(
                      'assets/branding/app_icon.png',
                      width: 30,
                      height: 30,
                      fit: BoxFit.cover,
                    ),
                  )
                : Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: style.accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(style.icon, size: 16, color: style.accent),
                  ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: style.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          style.badge,
                          style: AppTextStyles.label.copyWith(
                            fontSize: 10,
                            height: 1.2,
                            color: style.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          headline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label.copyWith(
                            fontSize: 12,
                            height: 1.25,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (subtitle.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 10.5,
                          height: 1.2,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (item.kind == TickerItemKind.bloodDonation &&
                item.bloodType != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.red.withValues(alpha: 0.25),
                  ),
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    item.bloodType!,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.red,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _headline(RecentDonorTickerItem item, bool isAr) {
    switch (item.kind) {
      case TickerItemKind.bloodDonation:
        return isAr
            ? 'شكرًا لـ ${item.donorName} على التبرع'
            : 'Thanks ${item.donorName} for donating';
      case TickerItemKind.moneyDonation:
        return isAr
            ? 'شكرًا لـ ${item.donorName} على المساهمة'
            : 'Thanks ${item.donorName} for contributing';
      case TickerItemKind.post:
        return isAr
            ? '${item.donorName} نشر في المجتمع'
            : '${item.donorName} posted';
    }
  }

  static String? _formatRelativeTime(DateTime? donatedAt, bool isAr) {
    if (donatedAt == null) return null;
    final diff = DateTime.now().difference(donatedAt);
    if (diff.isNegative || diff.inMinutes < 1) {
      return isAr ? 'الآن' : 'Just now';
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return isAr ? 'منذ $m د' : '${m}m ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return isAr ? 'منذ $h س' : '${h}h ago';
    }
    final d = diff.inDays;
    return isAr ? 'منذ $d ي' : '${d}d ago';
  }
}

class _CardVisualStyle {
  const _CardVisualStyle({
    required this.accent,
    required this.background,
    required this.border,
    required this.icon,
    required this.badge,
  });

  final Color accent;
  final Color background;
  final Color border;
  final IconData icon;
  final String badge;

  static _CardVisualStyle of(TickerItemKind kind, bool isAr) {
    switch (kind) {
      case TickerItemKind.bloodDonation:
        return _CardVisualStyle(
          accent: AppColors.red,
          background: const Color(0xFFFFF5F5),
          border: const Color(0xFFFECACA),
          icon: Icons.water_drop_rounded,
          badge: isAr ? 'تبرّع بالدم' : 'Blood',
        );
      case TickerItemKind.moneyDonation:
        return _CardVisualStyle(
          accent: AppColors.success,
          background: const Color(0xFFF0FDF4),
          border: const Color(0xFFBBF7D0),
          icon: Icons.volunteer_activism_rounded,
          badge: isAr ? 'تبرّع مالي' : 'Donation',
        );
      case TickerItemKind.post:
        return _CardVisualStyle(
          accent: AppColors.info,
          background: const Color(0xFFF0F9FF),
          border: const Color(0xFFBAE6FD),
          icon: Icons.forum_rounded,
          badge: isAr ? 'منشور' : 'Post',
        );
    }
  }
}
