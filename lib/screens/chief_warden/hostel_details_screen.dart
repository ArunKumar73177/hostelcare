import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/empty_state.dart';
import '../../models/hostel_model.dart';
import '../../models/user_model.dart';
import '../../providers/complaint_provider.dart';
import '../student/complaint_details_screen.dart';

/// Read-only hostel inspection screen for the Chief Warden.
class HostelDetailsScreen extends StatefulWidget {
  const HostelDetailsScreen({
    super.key,
    required this.hostel,
  });

  final HostelModel hostel;

  @override
  State<HostelDetailsScreen> createState() => _HostelDetailsScreenState();
}

class _HostelDetailsScreenState extends State<HostelDetailsScreen> {
  UserModel? _warden;
  UserModel? _assistantWarden;
  int _studentCount = 0;
  bool _loadingStaff = true;
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHostelMetadata());
  }

  Future<void> _loadHostelMetadata() async {
    final provider = context.read<ComplaintProvider>();
    UserModel? warden;
    UserModel? assistant;
    int students = 0;

    try {
      if (widget.hostel.wardenId != null) {
        warden = await provider.findUserById(widget.hostel.wardenId!);
      }
      if (widget.hostel.assistantWardenId != null) {
        assistant =
            await provider.findUserById(widget.hostel.assistantWardenId!);
      }
      assistant ??=
          await provider.findAssistantWardenForHostel(widget.hostel.hostelId);
      students = await provider.getHostelStudentCount(widget.hostel.hostelId);
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _warden = warden;
      _assistantWarden = assistant;
      _studentCount = students;
      _loadingStaff = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ComplaintProvider>();
    final hostelComplaints = provider.complaints
        .where((c) => c.hostelId == widget.hostel.hostelId)
        .toList();

    final pendingCount = hostelComplaints.where((c) => c.isPending).length;
    final inProgressCount =
        hostelComplaints.where((c) => c.isInProgress).length;
    final resolvedCount = hostelComplaints.where((c) => c.isResolved).length;
    final closedCount = hostelComplaints.where((c) => c.isClosed).length;

    final filtered = hostelComplaints.where((c) {
      return switch (_selectedFilter) {
        'All' => true,
        'Pending' => c.isPending,
        'In Progress' => c.isInProgress,
        'Resolved' => c.isResolved,
        'Closed' => c.isClosed,
        _ => true,
      };
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.hostel.hostelName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Administration & Capacity',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const Divider(height: 20),
                  if (_loadingStaff)
                    const LinearProgressIndicator()
                  else ...[
                    _StaffRow(
                      role: 'Warden',
                      user: _warden,
                      fallbackId: widget.hostel.wardenId,
                    ),
                    const SizedBox(height: 8),
                    _StaffRow(
                      role: 'Asst. Warden',
                      user: _assistantWarden,
                      fallbackId: widget.hostel.assistantWardenId,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const SizedBox(
                          width: 110,
                          child: Text(
                            'Students',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          '$_studentCount registered',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.65,
            children: [
              StatCard(
                label: 'Pending',
                count: pendingCount,
                icon: Icons.hourglass_top_rounded,
                color: AppColors.statusSubmitted,
              ),
              StatCard(
                label: 'In Progress',
                count: inProgressCount,
                icon: Icons.engineering_outlined,
                color: AppColors.statusInProgress,
              ),
              StatCard(
                label: 'Resolved',
                count: resolvedCount,
                icon: Icons.task_alt_rounded,
                color: AppColors.secondaryTeal,
              ),
              StatCard(
                label: 'Closed',
                count: closedCount,
                icon: Icons.lock_outline_rounded,
                color: AppColors.statusClosed,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Complaint History (Read-Only)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['All', 'Pending', 'In Progress', 'Resolved', 'Closed']
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f),
                        selected: _selectedFilter == f,
                        selectedColor: AppColors.primaryNavy,
                        labelStyle: TextStyle(
                          color: _selectedFilter == f
                              ? Colors.white
                              : AppColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _selectedFilter = f),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyState(
              title: 'No Complaints',
              message: 'No complaints found for this hostel and filter.',
              icon: Icons.inbox_outlined,
            )
          else
            ...filtered.map(
              (c) => ComplaintCard(
                complaint: c,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ComplaintDetailsScreen(
                        complaintId: c.complaintId,
                        readOnly: true,
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _StaffRow extends StatelessWidget {
  const _StaffRow({
    required this.role,
    required this.user,
    this.fallbackId,
  });

  final String role;
  final UserModel? user;
  final String? fallbackId;

  @override
  Widget build(BuildContext context) {
    final display = user != null
        ? '${user!.name} (${user!.loginId})'
        : (fallbackId != null && fallbackId!.isNotEmpty
            ? 'UID: $fallbackId'
            : 'Not Assigned');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            role,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            display,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
