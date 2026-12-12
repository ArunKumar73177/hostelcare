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
import 'assigned_complaints_screen.dart';
import 'investigation_screen.dart';

/// Dashboard for the Assistant Warden displaying assigned investigation tasks.
class AssistantDashboard extends StatefulWidget {
  const AssistantDashboard({super.key});

  @override
  State<AssistantDashboard> createState() => _AssistantDashboardState();
}

class _AssistantDashboardState extends State<AssistantDashboard> {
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

    final assignedCount = provider.totalCount;
    final pendingInvestigationCount = provider.pendingCount;
    final inProgressCount = provider.inProgressCount;
    final completedInvestigationCount =
        provider.resolvedCount + provider.closedCount;

    final recentAssigned = provider.complaints.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('HostelCare • Asst. Warden'),
        actions: [
          IconButton(
            tooltip: 'Assigned Tasks',
            icon: const Icon(Icons.assignment_ind_outlined),
            onPressed: () => _openAssignedList(context),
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
            _buildHeader(context, user.name, user.loginId, hostelName),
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
                  label: 'Assigned Complaints',
                  count: assignedCount,
                  icon: Icons.assignment_ind_outlined,
                  color: AppColors.primaryNavy,
                  onTap: () => _openAssignedList(context),
                ),
                StatCard(
                  label: 'Pending Investigations',
                  count: pendingInvestigationCount,
                  icon: Icons.manage_search_rounded,
                  color: AppColors.statusUnderReview,
                  onTap: () => _openAssignedList(
                    context,
                    initialFilter: 'Pending',
                  ),
                ),
                StatCard(
                  label: 'In-Progress Tasks',
                  count: inProgressCount,
                  icon: Icons.engineering_outlined,
                  color: AppColors.statusInProgress,
                  onTap: () => _openAssignedList(
                    context,
                    initialFilter: AppConstants.statusInProgress,
                  ),
                ),
                StatCard(
                  label: 'Completed Tasks',
                  count: completedInvestigationCount,
                  icon: Icons.task_alt_rounded,
                  color: AppColors.secondaryTeal,
                  onTap: () => _openAssignedList(
                    context,
                    initialFilter: 'Completed',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            CustomButton(
              label: 'View All Assigned Investigations',
              icon: Icons.list_alt_rounded,
              backgroundColor: AppColors.secondaryTeal,
              onPressed: () => _openAssignedList(context),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Assigned Complaints',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                TextButton(
                  onPressed: () => _openAssignedList(context),
                  child: const Text('See All'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (provider.isLoading && recentAssigned.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: LoadingWidget(message: 'Loading assigned complaints...'),
              )
            else if (recentAssigned.isEmpty)
              const EmptyState(
                title: 'No Assigned Investigations',
                message:
                    'When your hostel Warden assigns a complaint for physical inspection, it will appear here.',
                icon: Icons.assignment_turned_in_outlined,
              )
            else
              ...recentAssigned.map(
                (c) => ComplaintCard(
                  complaint: c,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => InvestigationScreen(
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

  Widget _buildHeader(
    BuildContext context,
    String name,
    String loginId,
    String hostelName,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryNavy, AppColors.primaryNavyLight],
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
            child: const Icon(Icons.engineering_rounded, color: Colors.white),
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
                  'Assistant Warden • $hostelName ($loginId)',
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

  void _openAssignedList(
    BuildContext context, {
    String initialFilter = 'All',
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AssignedComplaintsScreen(initialFilter: initialFilter),
      ),
    );
  }
}
