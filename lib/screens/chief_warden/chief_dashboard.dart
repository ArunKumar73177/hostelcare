import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_widget.dart';
import '../../models/complaint_model.dart';
import '../../models/hostel_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaint_provider.dart';
import 'hostel_details_screen.dart';
import 'hostel_overview_screen.dart';
import 'reports_screen.dart';

/// Institution-wide read-only monitoring dashboard for the Chief Warden.
class ChiefDashboard extends StatefulWidget {
  const ChiefDashboard({super.key});

  @override
  State<ChiefDashboard> createState() => _ChiefDashboardState();
}

class _ChiefDashboardState extends State<ChiefDashboard> {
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

    final hostels = provider.hostels;
    final complaints = provider.complaints;
    final hostelSummaries = _buildHostelSummaries(hostels, complaints);

    return Scaffold(
      appBar: AppBar(
        title: const Text('HostelCare • Chief Warden'),
        actions: [
          IconButton(
            tooltip: 'Hostels',
            icon: const Icon(Icons.apartment_rounded),
            onPressed: () => _openHostelOverview(context),
          ),
          IconButton(
            tooltip: 'Reports',
            icon: const Icon(Icons.analytics_outlined),
            onPressed: () => _openReports(context),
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
            _buildHeader(context, user.name, user.loginId),
            const SizedBox(height: 18),
            _buildInstitutionKpis(provider, hostels.length),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    label: 'All Hostels',
                    icon: Icons.apartment_rounded,
                    onPressed: () => _openHostelOverview(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    label: 'Reports & Charts',
                    icon: Icons.bar_chart_rounded,
                    backgroundColor: AppColors.secondaryTeal,
                    onPressed: () => _openReports(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _buildStatusPieChartCard(context, provider),
            const SizedBox(height: 18),
            if (hostelSummaries.isNotEmpty) ...[
              _buildHostelBarChartCard(context, hostelSummaries),
              const SizedBox(height: 18),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Hostel-Wise Overview',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                TextButton(
                  onPressed: () => _openHostelOverview(context),
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (provider.isLoading && complaints.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: LoadingWidget(message: 'Loading institution metrics...'),
              )
            else if (hostelSummaries.isEmpty)
              const EmptyState(
                title: 'No Hostels Found',
                message:
                    'Add hostel documents in Firestore to monitor hostel-wise complaints.',
                icon: Icons.apartment_outlined,
              )
            else
              ...hostelSummaries.map(
                (summary) => _HostelSummaryTile(
                  summary: summary,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => HostelDetailsScreen(
                          hostel: summary.hostel,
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

  Widget _buildHeader(BuildContext context, String name, String loginId) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryNavyDark, AppColors.primaryNavy],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.secondaryTeal.withValues(alpha: 0.25),
            child: const Icon(
              Icons.account_balance_rounded,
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
                  'Chief Warden • Institution Overview ($loginId)',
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

  Widget _buildInstitutionKpis(
    ComplaintProvider provider,
    int totalHostels,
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
          label: 'Total Hostels',
          count: totalHostels,
          icon: Icons.apartment_rounded,
          color: AppColors.primaryNavy,
          onTap: () => _openHostelOverview(context),
        ),
        StatCard(
          label: 'Total Students',
          count: provider.totalStudentsCount,
          icon: Icons.groups_outlined,
          color: AppColors.info,
        ),
        StatCard(
          label: 'Total Complaints',
          count: provider.totalCount,
          icon: Icons.assignment_outlined,
          color: AppColors.primaryNavyLight,
          onTap: () => _openReports(context),
        ),
        StatCard(
          label: 'Pending Complaints',
          count: provider.pendingCount,
          icon: Icons.pending_actions_rounded,
          color: AppColors.statusReopened,
        ),
        StatCard(
          label: 'In Progress',
          count: provider.inProgressCount,
          icon: Icons.engineering_outlined,
          color: AppColors.statusInProgress,
        ),
        StatCard(
          label: 'Resolved / Closed',
          count: provider.resolvedCount + provider.closedCount,
          icon: Icons.verified_outlined,
          color: AppColors.secondaryTeal,
        ),
      ],
    );
  }

  Widget _buildStatusPieChartCard(
    BuildContext context,
    ComplaintProvider provider,
  ) {
    final pending = provider.pendingCount;
    final inProgress = provider.inProgressCount;
    final resolved = provider.resolvedCount;
    final closed = provider.closedCount;
    final total = pending + inProgress + resolved + closed;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Complaint Status Distribution',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            if (total == 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No complaint data available yet for charts.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ),
              )
            else
              Row(
                children: [
                  SizedBox(
                    height: 160,
                    width: 160,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 34,
                        sections: [
                          if (pending > 0)
                            PieChartSectionData(
                              value: pending.toDouble(),
                              color: AppColors.statusSubmitted,
                              title: '$pending',
                              radius: 42,
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          if (inProgress > 0)
                            PieChartSectionData(
                              value: inProgress.toDouble(),
                              color: AppColors.statusInProgress,
                              title: '$inProgress',
                              radius: 42,
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          if (resolved > 0)
                            PieChartSectionData(
                              value: resolved.toDouble(),
                              color: AppColors.secondaryTeal,
                              title: '$resolved',
                              radius: 42,
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          if (closed > 0)
                            PieChartSectionData(
                              value: closed.toDouble(),
                              color: AppColors.statusClosed,
                              title: '$closed',
                              radius: 42,
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ChartLegendItem(
                          color: AppColors.statusSubmitted,
                          label: 'Pending',
                          value: pending,
                        ),
                        _ChartLegendItem(
                          color: AppColors.statusInProgress,
                          label: 'In Progress',
                          value: inProgress,
                        ),
                        _ChartLegendItem(
                          color: AppColors.secondaryTeal,
                          label: 'Resolved',
                          value: resolved,
                        ),
                        _ChartLegendItem(
                          color: AppColors.statusClosed,
                          label: 'Closed',
                          value: closed,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHostelBarChartCard(
    BuildContext context,
    List<_HostelComplaintSummary> summaries,
  ) {
    final displayList = summaries.take(5).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hostel Pending vs Completed Comparison',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Blue: Pending/Active • Teal: Resolved/Closed',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 190,
              child: BarChart(
                BarChartData(
                  gridData: const FlGridData(
                    show: true,
                    drawVerticalLine: false,
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (val, meta) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= displayList.length) {
                            return const SizedBox.shrink();
                          }
                          final shortName = displayList[idx]
                              .hostel
                              .hostelName
                              .replaceAll(' Hostel', '');
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              shortName.length > 8
                                  ? '${shortName.substring(0, 7)}…'
                                  : shortName,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(displayList.length, (i) {
                    final s = displayList[i];
                    final activeCount = (s.pending + s.inProgress).toDouble();
                    final doneCount = (s.resolved + s.closed).toDouble();
                    return BarChartGroupData(
                      x: i,
                      barsSpace: 4,
                      barRods: [
                        BarChartRodData(
                          toY: activeCount,
                          color: AppColors.statusSubmitted,
                          width: 12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        BarChartRodData(
                          toY: doneCount,
                          color: AppColors.secondaryTeal,
                          width: 12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_HostelComplaintSummary> _buildHostelSummaries(
    List<HostelModel> hostels,
    List<ComplaintModel> complaints,
  ) {
    final map = <String, List<ComplaintModel>>{};
    for (final c in complaints) {
      map.putIfAbsent(c.hostelId, () => []).add(c);
    }

    final list = hostels.map((h) {
      final items = map[h.hostelId] ?? const <ComplaintModel>[];
      return _HostelComplaintSummary(
        hostel: h,
        total: items.length,
        pending: items.where((c) => c.isPending).length,
        inProgress: items.where((c) => c.isInProgress).length,
        resolved: items.where((c) => c.isResolved).length,
        closed: items.where((c) => c.isClosed).length,
      );
    }).toList();

    list.sort((a, b) => b.pending.compareTo(a.pending));
    return list;
  }

  void _openHostelOverview(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const HostelOverviewScreen()),
    );
  }

  void _openReports(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ReportsScreen()),
    );
  }
}

class _HostelComplaintSummary {
  const _HostelComplaintSummary({
    required this.hostel,
    required this.total,
    required this.pending,
    required this.inProgress,
    required this.resolved,
    required this.closed,
  });

  final HostelModel hostel;
  final int total;
  final int pending;
  final int inProgress;
  final int resolved;
  final int closed;
}

class _ChartLegendItem extends StatelessWidget {
  const _ChartLegendItem({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HostelSummaryTile extends StatelessWidget {
  const _HostelSummaryTile({
    required this.summary,
    required this.onTap,
  });

  final _HostelComplaintSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isHighPending = summary.pending >= 3;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      summary.hostel.hostelName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.primaryNavy,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  if (isHighPending)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'High Pending',
                        style: TextStyle(
                          color: AppColors.error,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  _MiniMetric('Total', summary.total, AppColors.primaryNavy),
                  _MiniMetric(
                    'Pending',
                    summary.pending,
                    AppColors.statusSubmitted,
                  ),
                  _MiniMetric(
                    'In Progress',
                    summary.inProgress,
                    AppColors.statusInProgress,
                  ),
                  _MiniMetric(
                    'Resolved',
                    summary.resolved,
                    AppColors.secondaryTeal,
                  ),
                  _MiniMetric(
                    'Closed',
                    summary.closed,
                    AppColors.statusClosed,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric(this.label, this.count, this.color);

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
