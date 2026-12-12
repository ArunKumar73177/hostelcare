import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_widget.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaint_provider.dart';
import 'all_complaints_screen.dart';
import 'complaint_review_screen.dart';

/// Dashboard for the Warden of a specific hostel.
class WardenDashboard extends StatefulWidget {
  const WardenDashboard({super.key});

  @override
  State<WardenDashboard> createState() => _WardenDashboardState();
}

class _WardenDashboardState extends State<WardenDashboard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().currentUser;
      context.read<ComplaintProvider>().bindForUser(user);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<ComplaintProvider>();
    final user = auth.currentUser;

    if (user == null) {
      return const Scaffold(body: LoadingWidget(message: 'Loading profile...'));
    }

    final hostelName =
        auth.assignedHostel?.hostelName ?? user.hostelId ?? 'Assigned Hostel';

    final newCount = provider.submittedCount + provider.reopenedCount;
    final reviewCount = provider.underReviewCount + provider.verifiedCount;
    final recentComplaints = provider.complaints.take(6).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('HostelCare • Warden'),
        actions: [
          IconButton(
            tooltip: 'All Hostel Complaints',
            icon: const Icon(Icons.list_alt_rounded),
            onPressed: () => _openAllComplaints(context),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => showLogoutConfirmationDialog(context, auth),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => provider.bindForUser(user),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildHeaderCard(context, user.name, user.loginId, hostelName),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: [
                StatCard(
                  label: 'Total Complaints',
                  count: provider.totalCount,
                  icon: Icons.assignment_outlined,
                  color: AppColors.primaryNavy,
                  onTap: () => _openAllComplaints(context),
                ),
                StatCard(
                  label: 'New / Reopened',
                  count: newCount,
                  icon: Icons.mark_email_unread_outlined,
                  color: AppColors.statusSubmitted,
                  onTap: () => _openAllComplaints(
                    context,
                    initialFilter: AppConstants.statusSubmitted,
                  ),
                ),
                StatCard(
                  label: 'Under Review / Verified',
                  count: reviewCount,
                  icon: Icons.manage_search_rounded,
                  color: AppColors.statusUnderReview,
                  onTap: () => _openAllComplaints(
                    context,
                    initialFilter: AppConstants.statusUnderReview,
                  ),
                ),
                StatCard(
                  label: 'In Progress',
                  count: provider.inProgressCount,
                  icon: Icons.engineering_outlined,
                  color: AppColors.statusInProgress,
                  onTap: () => _openAllComplaints(
                    context,
                    initialFilter: AppConstants.statusInProgress,
                  ),
                ),
                StatCard(
                  label: 'Resolved',
                  count: provider.resolvedCount,
                  icon: Icons.task_alt_rounded,
                  color: AppColors.secondaryTeal,
                  onTap: () => _openAllComplaints(
                    context,
                    initialFilter: AppConstants.statusResolved,
                  ),
                ),
                StatCard(
                  label: 'Closed by Students',
                  count: provider.closedCount,
                  icon: Icons.lock_outline_rounded,
                  color: AppColors.statusClosed,
                  onTap: () => _openAllComplaints(
                    context,
                    initialFilter: AppConstants.statusClosed,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            CustomButton(
              label: 'Browse & Filter All Hostel Complaints',
              icon: Icons.filter_list_rounded,
              onPressed: () => _openAllComplaints(context),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Hostel Complaints',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                TextButton(
                  onPressed: () => _openAllComplaints(context),
                  child: const Text('See All'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (provider.isLoading && recentComplaints.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: LoadingWidget(message: 'Loading hostel complaints...'),
              )
            else if (provider.errorMessage != null && recentComplaints.isEmpty)
              EmptyState(
                title: 'Error Loading Complaints',
                message: provider.errorMessage!,
                icon: Icons.error_outline_rounded,
              )
            else if (recentComplaints.isEmpty)
              const EmptyState(
                title: 'No Complaints in Hostel',
                message:
                    'All caught up! Complaints submitted by students in this hostel will appear here.',
                icon: Icons.inbox_outlined,
              )
            else
              ...recentComplaints.map(
                (c) => ComplaintCard(
                  complaint: c,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ComplaintReviewScreen(
                          complaintId: c.complaintId,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(
    BuildContext context,
    String name,
    String loginId,
    String hostelName,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryNavy, AppColors.secondaryTealDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.white.withValues(alpha: 0.16),
            child: const Icon(
              Icons.admin_panel_settings_outlined,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Warden • $hostelName ($loginId)',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openAllComplaints(
    BuildContext context, {
    String initialFilter = 'All',
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AllComplaintsScreen(initialFilter: initialFilter),
      ),
    );
  }
}
