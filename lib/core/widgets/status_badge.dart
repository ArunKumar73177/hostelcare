import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_constants.dart';

/// Reusable pill badge for complaint status or priority.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.isPriority = false,
    this.compact = false,
  });

  final String label;
  final bool isPriority;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = isPriority ? _priorityStyle(label) : _statusStyle(label);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: style.foreground.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            style.icon,
            size: compact ? 12 : 14,
            color: style.foreground,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: style.foreground,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  static _BadgeStyle _statusStyle(String status) {
    switch (status) {
      case AppConstants.statusSubmitted:
        return const _BadgeStyle(
          foreground: AppColors.statusSubmitted,
          background: AppColors.statusSubmittedBg,
          icon: Icons.mark_email_unread_outlined,
        );
      case AppConstants.statusUnderReview:
        return const _BadgeStyle(
          foreground: AppColors.statusUnderReview,
          background: AppColors.statusUnderReviewBg,
          icon: Icons.manage_search_rounded,
        );
      case AppConstants.statusVerified:
        return const _BadgeStyle(
          foreground: AppColors.statusVerified,
          background: AppColors.statusVerifiedBg,
          icon: Icons.verified_outlined,
        );
      case AppConstants.statusInProgress:
        return const _BadgeStyle(
          foreground: AppColors.statusInProgress,
          background: AppColors.statusInProgressBg,
          icon: Icons.engineering_outlined,
        );
      case AppConstants.statusResolved:
        return const _BadgeStyle(
          foreground: AppColors.statusResolved,
          background: AppColors.statusResolvedBg,
          icon: Icons.task_alt_rounded,
        );
      case AppConstants.statusReopened:
        return const _BadgeStyle(
          foreground: AppColors.statusReopened,
          background: AppColors.statusReopenedBg,
          icon: Icons.replay_circle_filled_outlined,
        );
      case AppConstants.statusClosed:
        return const _BadgeStyle(
          foreground: AppColors.statusClosed,
          background: AppColors.statusClosedBg,
          icon: Icons.lock_outline_rounded,
        );
      default:
        return const _BadgeStyle(
          foreground: AppColors.textSecondary,
          background: AppColors.surfaceVariant,
          icon: Icons.info_outline,
        );
    }
  }

  static _BadgeStyle _priorityStyle(String priority) {
    switch (priority) {
      case AppConstants.priorityLow:
        return const _BadgeStyle(
          foreground: AppColors.priorityLow,
          background: AppColors.priorityLowBg,
          icon: Icons.arrow_downward_rounded,
        );
      case AppConstants.priorityMedium:
        return const _BadgeStyle(
          foreground: AppColors.priorityMedium,
          background: AppColors.priorityMediumBg,
          icon: Icons.remove_rounded,
        );
      case AppConstants.priorityHigh:
        return const _BadgeStyle(
          foreground: AppColors.priorityHigh,
          background: AppColors.priorityHighBg,
          icon: Icons.arrow_upward_rounded,
        );
      case AppConstants.priorityUrgent:
        return const _BadgeStyle(
          foreground: AppColors.priorityUrgent,
          background: AppColors.priorityUrgentBg,
          icon: Icons.priority_high_rounded,
        );
      default:
        return const _BadgeStyle(
          foreground: AppColors.textSecondary,
          background: AppColors.surfaceVariant,
          icon: Icons.flag_outlined,
        );
    }
  }
}

class _BadgeStyle {
  const _BadgeStyle({
    required this.foreground,
    required this.background,
    required this.icon,
  });

  final Color foreground;
  final Color background;
  final IconData icon;
}
