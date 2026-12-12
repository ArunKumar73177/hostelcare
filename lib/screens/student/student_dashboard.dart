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
import 'complaint_details_screen.dart';
import 'create_complaint_screen.dart';
import 'my_complaints_screen.dart';
import 'student_profile_screen.dart';

/// Primary dashboard for authenticated Students.
class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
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
    final complaintProvider = context.watch<ComplaintProvider>();
    final user = auth.currentUser;

    if (user == null) {
      return const Scaffold(body: LoadingWidget(message: 'Loading profile...'));
    }

    final hostelName =
        auth.assignedHostel?.hostelName ?? user.hostelId ?? 'Assigned Hostel';
    final recentComplaints = complaintProvider.complaints.take(5).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('HostelCare • Student'),
        actions: [
          IconButton(
            tooltip: 'My Complaints',
            icon: const Icon(Icons.list_alt_rounded),
            onPressed: () => _openMyComplaints(context),
          ),
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const StudentProfileScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => showLogoutConfirmationDialog(context, auth),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateComplaint(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Complaint'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          complaintProvider.bindForUser(user);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
          children: [
            _buildWelcomeBanner(context, user.name, hostelName, user.roomNumber),
            const SizedBox(height: 18),
            _buildStatsGrid(context, complaintProvider),
            const SizedBox(height: 18),
            CustomButton(
              label: 'Create New Complaint',
              icon: Icons.add_circle_outline_rounded,
              backgroundColor: AppColors.secondaryTeal,
              onPressed: () => _openCreateComplaint(context),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Complaints',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                TextButton(
                  onPressed: () => _openMyComplaints(context),
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (complaintProvider.isLoading && recentComplaints.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: LoadingWidget(message: 'Loading your complaints...'),
              )
            else if (complaintProvider.errorMessage != null &&
                recentComplaints.isEmpty)
              EmptyState(
                title: 'Unable to Load Complaints',
                message: complaintProvider.errorMessage!,
                icon: Icons.error_outline_rounded,
              )
            else if (recentComplaints.isEmpty)
              EmptyState(
                title: 'No Complaints Yet',
                message:
                    'Facing a maintenance issue in your room or hostel? Submit a complaint and track its progress here.',
                icon: Icons.check_circle_outline_rounded,
                actionLabel: 'Register Complaint',
                onAction: () => _openCreateComplaint(context),
              )
            else
              ...recentComplaints.map(
                (complaint) => ComplaintCard(
                  complaint: complaint,
                  showStudentInfo: false,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ComplaintDetailsScreen(
                          complaintId: complaint.complaintId,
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

  Widget _buildWelcomeBanner(
    BuildContext context,
    String name,
    String hostelName,
    String? roomNumber,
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
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNavy.withValues(alpha: 0.2),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                child: const Icon(Icons.school_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back,',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _BannerChip(
                icon: Icons.apartment_rounded,
                label: hostelName,
              ),
              _BannerChip(
                icon: Icons.meeting_room_outlined,
                label: roomNumber != null ? 'Room $roomNumber' : 'Room N/A',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(
    BuildContext context,
    ComplaintProvider provider,
  ) {
    return GridView.count(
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
          onTap: () => _openMyComplaints(context),
        ),
        StatCard(
          label: 'Pending',
          count: provider.pendingCount,
          icon: Icons.hourglass_top_rounded,
          color: AppColors.statusSubmitted,
          onTap: () => _openMyComplaints(context, initialFilter: 'Pending'),
        ),
        StatCard(
          label: 'In Progress',
          count: provider.inProgressCount,
          icon: Icons.engineering_outlined,
          color: AppColors.statusInProgress,
          onTap: () => _openMyComplaints(
            context,
            initialFilter: AppConstants.statusInProgress,
          ),
        ),
        StatCard(
          label: 'Resolved / Closed',
          count: provider.resolvedCount + provider.closedCount,
          icon: Icons.task_alt_rounded,
          color: AppColors.secondaryTeal,
          onTap: () => _openMyComplaints(
            context,
            initialFilter: AppConstants.statusResolved,
          ),
        ),
      ],
    );
  }

  void _openCreateComplaint(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CreateComplaintScreen(),
      ),
    );
  }

  void _openMyComplaints(BuildContext context, {String initialFilter = 'All'}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MyComplaintsScreen(initialFilter: initialFilter),
      ),
    );
  }
}

class _BannerChip extends StatelessWidget {
  const _BannerChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
