import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/constants/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../core/utils/request_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../blood_request/domain/entities/blood_request.dart';
import '../../domain/entities/home_data.dart';
import 'home_redesign_widgets.dart';

class FeedCard extends StatelessWidget {
  const FeedCard({
    super.key,
    required this.child,
    this.dark = false,
    this.padding = const EdgeInsets.all(12),
  });
  final Widget child;
  final bool dark;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      gradient: dark
          ? const LinearGradient(colors: [Color(0xFF292524), Color(0xFF1C1917)])
          : null,
      color: dark ? null : Colors.white,
      borderRadius: BorderRadius.circular(dark ? 22 : 16),
      border: dark ? null : Border.all(color: AppColors.border),
      boxShadow: dark
          ? null
          : [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
    ),
    child: child,
  );
}

class DonationReadinessCard extends StatelessWidget {
  const DonationReadinessCard({
    super.key,
    required this.isAvailable,
    required this.bloodType,
    required this.onChanged,
    this.loading = false,
    this.lastDonationAt,
  });
  final bool isAvailable, loading;
  final String bloodType;
  final ValueChanged<bool> onChanged;
  final DateTime? lastDonationAt;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final title = lang == 'ar'
        ? 'أنت متبرع $bloodType'
        : 'You are a $bloodType donor';
    final statusCaption = isAvailable ? t.availabilityLabel : t.unavailableNow;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: homeDark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: homeCrimson,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              bloodType,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  formatLastDonationRelative(lastDonationAt, lang),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFFA8A29E),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 26,
                child: loading
                    ? const Center(
                        child: AppLoader(size: 18, color: Colors.white),
                      )
                    : Transform.scale(
                        scale: 0.85,
                        child: Switch.adaptive(
                          key: const Key('home-availability'),
                          value: isAvailable,
                          onChanged: onChanged,
                          activeThumbColor: Colors.white,
                          activeTrackColor: homeCrimson,
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: const Color(0xFF3F3A38),
                        ),
                      ),
              ),
              const SizedBox(height: 1),
              Text(
                statusCaption,
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFFD6D3D1),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class UrgentRequestCard extends StatelessWidget {
  const UrgentRequestCard({
    super.key,
    required this.request,
    required this.onDonate,
    required this.onShare,
    this.onCall,
    this.onReport,
    this.onViewMine,
    this.distanceKm,
    this.canDonate = true,
  });
  final BloodRequest request;
  final VoidCallback onDonate, onShare;
  final VoidCallback? onCall, onReport, onViewMine;
  final double? distanceKm;
  final bool canDonate;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final pledged = request.myPledge == PledgeStatus.onTheWay;
    final donated = request.myPledge == PledgeStatus.donated;
    final total = request.bagsNeeded.clamp(1, 20);
    final done = request.bagsCollected.clamp(0, total);
    final remaining = (total - done).clamp(0, total);
    final progress = (done / total).clamp(0.0, 1.0);
    final subtitleParts = <String>[
      if (request.governorate != null) request.governorate!.of(lang),
      if (distanceKm != null)
        lang == 'ar' ? '${_km(distanceKm!)} كم منك' : '${_km(distanceKm!)} km away'
      else if (request.district != null && request.district!.of(lang).isNotEmpty)
        request.district!.of(lang),
    ];
    final providedText = lang == 'ar'
        ? 'تم توفير $done من $total أكياس'
        : '$done of $total bags collected';
    final remainingText = lang == 'ar' ? 'متبقي $remaining' : '$remaining left';
    final callLabel = lang == 'ar' ? 'اتصل' : 'Call';
    final primaryLabel = request.isMine
        ? t.viewMyRequests
        : donated
        ? t.alreadyDonatedLabel
        : pledged
        ? t.viewPledge
        : (lang == 'ar' ? 'هتبرع' : t.iWillDonate);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAE6E2), width: 0.7),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15.5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: homeCrimson,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      urgencyLabel(t, request.urgency),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (request.deadline != null) ...[
                    const Icon(
                      Icons.access_time_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      timeLeftLabel(t, request.deadline!, DateTime.now()),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  if (onReport != null) ...[
                    const SizedBox(width: 4),
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: PopupMenuButton<String>(
                        key: Key('urgent-menu-${request.id}'),
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.more_vert_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        onSelected: (v) =>
                            v == 'share' ? onShare() : onReport!(),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'share',
                            child: Text(t.shareRequest),
                          ),
                          PopupMenuItem(
                            value: 'report',
                            child: Text(t.reportAction),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: homeBlushBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          request.bloodType,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: homeCrimson,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request.hospitalName,
                              key: const ValueKey('urgent-hospital'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: homeDark,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (subtitleParts.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                subtitleParts.join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if ((request.notes ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      request.notes!.trim(),
                      key: const ValueKey('urgent-notes'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 13),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          providedText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: homeDark,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        remainingText,
                        style: const TextStyle(
                          color: homeCrimson,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress == 0 ? 0.06 : progress,
                      minHeight: 5,
                      backgroundColor: const Color(0xFFEFECE9),
                      color: homeCrimson,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: SizedBox(
                          height: 44,
                          child: FilledButton(
                            onPressed: request.isMine
                                ? onViewMine
                                : donated
                                ? null
                                : (pledged || canDonate ? onDonate : null),
                            style: FilledButton.styleFrom(
                              backgroundColor: homeCrimson,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: const Color(0xFFE7E4E0),
                              disabledForegroundColor: AppColors.muted,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              primaryLabel,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: onCall ?? onDonate,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: homeDark,
                              side: const BorderSide(
                                color: Color(0xFFDFDBD6),
                                width: 0.75,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            icon: const Icon(Icons.phone_outlined, size: 16),
                            label: Text(
                              callLabel,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _km(double d) => d < 10 ? d.toStringAsFixed(1) : d.round().toString();

class CompactRequestCard extends StatelessWidget {
  const CompactRequestCard({
    super.key,
    required this.request,
    required this.onDonate,
    this.onShare,
    this.onReport,
    this.distanceKm,
    this.canDonate = true,
    this.highlightUrgent = false,
  });
  final BloodRequest request;
  final VoidCallback onDonate;
  final VoidCallback? onShare, onReport;

  /// All Requests only: small red "عاجل" badge on urgent cards; the card
  /// itself stays identical to the normal/home card. Other screens unchanged.
  final bool highlightUrgent;

  /// Straight-line distance from the phone to the hospital pin, only set after
  /// the user opted in to sorting by distance.
  final double? distanceKm;
  final bool canDonate;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final pledged = request.myPledge == PledgeStatus.onTheWay;
    final donated = request.myPledge == PledgeStatus.donated;
    final label = donated
        ? t.alreadyDonatedLabel
        : pledged
        ? t.viewPledge
        : (lang == 'ar' ? 'هتبرع' : t.donateAction);
    final headerText = request.deadline != null
        ? timeLeftLabel(t, request.deadline!, DateTime.now())
        : urgencyLabel(t, request.urgency);
    final urgent = highlightUrgent && request.urgency == Urgency.critical;
    final subtitleParts = <String>[
      if (donated && request.myDonatedAt != null)
        lang == 'ar'
            ? 'تبرعت يوم ${DateFormat.yMMMd('ar').format(request.myDonatedAt!.toLocal())}'
            : 'Donated ${DateFormat.yMMMd('en').format(request.myDonatedAt!.toLocal())}',
      t.bagsNeeded(request.bagsNeeded), 
      if (distanceKm != null)
        lang == 'ar' ? '${_km(distanceKm!)} كم منك' : '${_km(distanceKm!)} km away'
      else if (placeLine(request, lang).isNotEmpty)
        placeLine(request, lang),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAE6E2), width: 0.7),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15.5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: homeDark,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7.5), 
              child: Row(
                children: [
                  if (urgent) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.red,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.bolt_rounded,
                            color: Colors.white,
                            size: 13,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            lang == 'ar' ? 'عاجل' : 'Urgent',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      headerText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (onShare != null || (onReport != null && !request.isMine))
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: PopupMenuButton<String>(
                        key: Key('request-menu-${request.id}'),
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.more_horiz_rounded,
                          color: Colors.white70,
                          size: 18,
                        ),
                        onSelected: (v) =>
                            v == 'share' ? onShare?.call() : onReport?.call(),
                        itemBuilder: (_) => [
                          if (onShare != null)
                            PopupMenuItem(
                              value: 'share',
                              child: Text(t.shareRequest),
                            ),
                          if (onReport != null && !request.isMine)
                            PopupMenuItem(
                              value: 'report',
                              child: Text(t.reportAction),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: homeBlushBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      request.bloodType,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: homeCrimson,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request.hospitalName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: homeDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitleParts.join(' · '),
                          key: distanceKm != null
                              ? const Key('distance-label')
                              : null,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 38,
                    child: FilledButton(
                      onPressed: request.isMine || donated
                          ? null
                          : (pledged || canDonate ? onDonate : null),
                      style: FilledButton.styleFrom(
                        backgroundColor: homeDark,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFE7E4E0),
                        disabledForegroundColor: AppColors.muted,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CommunityPostCard extends StatelessWidget {
  const CommunityPostCard({
    super.key,
    required this.post,
    this.onReact,
    this.onReport,
    this.onDelete,
  });
  final CommunityPost post;
  final ValueChanged<PostReaction>? onReact;
  final VoidCallback? onReport, onDelete;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ink.withValues(alpha: 0.06)),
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
          Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 40),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      radius: 16,
                      backgroundColor: Color(0xFFFFF0EE),
                      child: AppIcon(
                        AppIcons.userOutline,
                        color: AppColors.muted,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post.authorName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            DateFormat.yMMMd(locale)
                                .add_jm()
                                .format(post.createdAt.toLocal()),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (post.isMine ? onDelete != null : onReport != null)
                Positioned(
                  top: 0,
                  left: 0,
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: PopupMenuButton<String>(
                      key: Key('post-menu-${post.id}'),
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.more_vert, size: 20),
                      onSelected: (v) =>
                          v == 'delete' ? onDelete?.call() : onReport?.call(),
                      itemBuilder: (_) => [
                        if (post.isMine)
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(t.deletePostAction),
                          )
                        else
                          PopupMenuItem(
                            value: 'report',
                            child: Text(t.reportAction),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            post.text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _ReactionButton(
                key: Key('like-${post.id}'),
                selectedColor: Colors.black,
                icon: post.myReaction == PostReaction.like
                    ? Icons.thumb_up
                    : Icons.thumb_up_outlined,
                label: t.likeAction,
                count: post.likes,
                selected: post.myReaction == PostReaction.like,
                onTap: onReact == null
                    ? null
                    : () => onReact!(PostReaction.like),
              ),
              const SizedBox(width: 8),
              _ReactionButton(
                key: Key('dislike-${post.id}'),
                icon: post.myReaction == PostReaction.dislike
                    ? Icons.thumb_down
                    : Icons.thumb_down_outlined,
                label: t.dislikeAction,
                count: post.dislikes,
                selected: post.myReaction == PostReaction.dislike,
                onTap: onReact == null
                    ? null
                    : () => onReact!(PostReaction.dislike),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.selectedColor = AppColors.red,
  });
  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback? onTap;
  final Color selectedColor;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 32, minWidth: 48),
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: selected
              ? selectedColor.withValues(alpha: 0.08)
              : const Color(0xFFF7F7F7),
          border: Border.all(
            color: selected
                ? selectedColor.withValues(alpha: 0.2)
                : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? selectedColor : AppColors.muted,
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: selected ? selectedColor : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
