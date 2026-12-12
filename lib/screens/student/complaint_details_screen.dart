import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/complaint_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaint_provider.dart';
import '../../services/notification_service.dart';

/// Detailed complaint view with investigation/resolution photos, timeline, and student closure/reopen actions.
class ComplaintDetailsScreen extends StatefulWidget {
  const ComplaintDetailsScreen({
    super.key,
    required this.complaintId,
    this.readOnly = false,
  });

  final String complaintId;
  final bool readOnly;

  @override
  State<ComplaintDetailsScreen> createState() => _ComplaintDetailsScreenState();
}

class _ComplaintDetailsScreenState extends State<ComplaintDetailsScreen> {
  Future<void> _handleClose(ComplaintModel complaint) async {
    final feedbackController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Complaint Closure'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Confirm that the issue has been resolved satisfactorily. Once closed, no further edits can be made.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feedbackController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Closing feedback (optional)',
                hintText: 'e.g., Issue fixed properly, thank you.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Close Complaint'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      feedbackController.dispose();
      return;
    }

    final student = context.read<AuthProvider>().currentUser;
    if (student == null) {
      feedbackController.dispose();
      return;
    }

    final provider = context.read<ComplaintProvider>();
    final ok = await provider.closeComplaint(
      complaint: complaint,
      student: student,
      feedbackRemarks: feedbackController.text,
    );
    feedbackController.dispose();

    if (!mounted) return;
    if (ok) {
      NotificationService.showSuccess(
        context,
        'Complaint closed successfully.',
      );
    } else {
      NotificationService.showError(
        context,
        provider.errorMessage ?? 'Unable to close complaint.',
      );
    }
  }

  Future<void> _handleReopen(ComplaintModel complaint) async {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reopen Complaint'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Explain why the resolution was unsatisfactory so the Warden can re-examine the issue.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Reason for reopening *',
                  hintText: 'Describe what is still unresolved...',
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 5) {
                    return 'Please enter at least 5 characters.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Reopen'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      reasonController.dispose();
      return;
    }

    final student = context.read<AuthProvider>().currentUser;
    if (student == null) {
      reasonController.dispose();
      return;
    }

    final provider = context.read<ComplaintProvider>();
    final ok = await provider.reopenComplaint(
      complaint: complaint,
      student: student,
      reason: reasonController.text,
    );
    reasonController.dispose();

    if (!mounted) return;
    if (ok) {
      NotificationService.showInfo(
        context,
        'Complaint reopened for Warden review.',
      );
    } else {
      NotificationService.showError(
        context,
        provider.errorMessage ?? 'Unable to reopen complaint.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final complaintProvider = context.watch<ComplaintProvider>();
    final currentUser = context.watch<AuthProvider>().currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Complaint Details')),
      body: StreamBuilder<ComplaintModel?>(
        stream: complaintProvider.watchComplaint(widget.complaintId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading complaint details...');
          }
          if (snapshot.hasError) {
            return EmptyState(
              title: 'Error Loading Complaint',
              message: snapshot.error.toString(),
              icon: Icons.error_outline_rounded,
            );
          }

          final complaint = snapshot.data;
          if (complaint == null) {
            return const EmptyState(
              title: 'Complaint Not Found',
              message: 'This complaint record may have been removed.',
              icon: Icons.find_in_page_outlined,
            );
          }

          final canStudentAct = !widget.readOnly &&
              currentUser != null &&
              currentUser.role == AppConstants.roleStudent &&
              currentUser.uid == complaint.studentId &&
              complaint.status == AppConstants.statusResolved;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSummaryCard(context, complaint),
              if (complaint.imageUrl != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: CloudinaryImageCard(
                      imageUrl: complaint.imageUrl!,
                      caption: 'Reported Issue Photograph',
                    ),
                  ),
                ),
              ],
              if (complaint.investigationRemarks != null ||
                  complaint.investigationImage != null ||
                  complaint.assignedToName != null) ...[
                const SizedBox(height: 16),
                _buildInvestigationCard(context, complaint),
              ],
              if (complaint.resolutionRemarks != null ||
                  complaint.resolutionImage != null) ...[
                const SizedBox(height: 16),
                _buildResolutionCard(context, complaint),
              ],
              if (canStudentAct) ...[
                const SizedBox(height: 16),
                _buildStudentDecisionCard(
                  context,
                  complaint,
                  complaintProvider.isSubmitting,
                ),
              ],
              const SizedBox(height: 16),
              _buildHistoryCard(context, complaintProvider),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, ComplaintModel complaint) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatusBadge(label: complaint.status),
                StatusBadge(label: complaint.priority, isPriority: true),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              complaint.title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              complaint.description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.5,
                  ),
            ),
            const Divider(height: 24),
            _InfoRow(
              icon: Icons.category_outlined,
              label: 'Category',
              value: complaint.category,
            ),
            _InfoRow(
              icon: Icons.person_outline_rounded,
              label: 'Student',
              value: complaint.roomNumber != null
                  ? '${complaint.studentName} (Room ${complaint.roomNumber})'
                  : complaint.studentName,
            ),
            if (complaint.hostelName != null)
              _InfoRow(
                icon: Icons.apartment_outlined,
                label: 'Hostel',
                value: complaint.hostelName!,
              ),
            _InfoRow(
              icon: Icons.calendar_today_outlined,
              label: 'Submitted',
              value: DateFormatter.formatDateTime(complaint.createdAt),
            ),
            _InfoRow(
              icon: Icons.update_rounded,
              label: 'Last Updated',
              value: DateFormatter.formatDateTime(complaint.updatedAt),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInvestigationCard(
    BuildContext context,
    ComplaintModel complaint,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.manage_search_rounded,
                  color: AppColors.statusUnderReview,
                ),
                const SizedBox(width: 8),
                Text(
                  'Investigation & Assignment',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primaryNavy,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (complaint.assignedToName != null)
              _InfoRow(
                icon: Icons.engineering_outlined,
                label: 'Assigned To',
                value: complaint.assignedToName!,
              ),
            if (complaint.investigationRemarks != null) ...[
              const SizedBox(height: 6),
              Text(
                'Remarks',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                complaint.investigationRemarks!,
                style: const TextStyle(color: AppColors.textPrimary, height: 1.4),
              ),
            ],
            if (complaint.investigationImage != null) ...[
              const SizedBox(height: 14),
              CloudinaryImageCard(
                imageUrl: complaint.investigationImage!,
                caption: 'Investigation Photograph',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResolutionCard(
    BuildContext context,
    ComplaintModel complaint,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.task_alt_rounded,
                  color: AppColors.secondaryTeal,
                ),
                const SizedBox(width: 8),
                Text(
                  'Resolution Details',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primaryNavy,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            if (complaint.resolutionRemarks != null) ...[
              const SizedBox(height: 10),
              Text(
                complaint.resolutionRemarks!,
                style: const TextStyle(color: AppColors.textPrimary, height: 1.4),
              ),
            ],
            if (complaint.resolutionImage != null) ...[
              const SizedBox(height: 14),
              CloudinaryImageCard(
                imageUrl: complaint.resolutionImage!,
                caption: 'Resolution Photograph',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStudentDecisionCard(
    BuildContext context,
    ComplaintModel complaint,
    bool isSubmitting,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.statusResolvedBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.secondaryTeal.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Awaiting Your Confirmation',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.secondaryTealDark,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Your Warden marked this complaint as Resolved. Inspect the work and confirm closure, or reopen if the issue persists.',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: CustomButton(
                  label: 'Reopen',
                  icon: Icons.replay_rounded,
                  isOutlined: true,
                  foregroundColor: AppColors.error,
                  isLoading: isSubmitting,
                  onPressed: () => _handleReopen(complaint),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CustomButton(
                  label: 'Close Issue',
                  icon: Icons.lock_outline_rounded,
                  backgroundColor: AppColors.success,
                  isLoading: isSubmitting,
                  onPressed: () => _handleClose(complaint),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(
    BuildContext context,
    ComplaintProvider complaintProvider,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status Timeline',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 14),
            StreamBuilder<List<ComplaintHistoryModel>>(
              stream:
                  complaintProvider.watchComplaintHistory(widget.complaintId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return ComplaintHistoryTimeline(
                  history: snapshot.data ?? const [],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
