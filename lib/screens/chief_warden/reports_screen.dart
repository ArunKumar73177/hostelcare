import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/empty_state.dart';
import '../../models/complaint_model.dart';
import '../../providers/complaint_provider.dart';
import '../student/complaint_details_screen.dart';

/// Institution-wide complaint analytics, category breakdown, and read-only reports.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedHostelId = 'ALL';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ComplaintProvider>();
    final hostels = provider.hostels;
    final filteredComplaints = _selectedHostelId == 'ALL'
        ? provider.complaints
        : provider.complaints
            .where((c) => c.hostelId == _selectedHostelId)
            .toList();

    final categoryCounts = <String, int>{};
    for (final cat in AppConstants.complaintCategories) {
      categoryCounts[cat] = 0;
    }
    for (final c in filteredComplaints) {
      categoryCounts[c.category] = (categoryCounts[c.category] ?? 0) + 1;
    }

    final sortedCategories = categoryCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(title: const Text('Institution Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: DropdownButtonFormField<String>(
                initialValue: _selectedHostelId,
                decoration: const InputDecoration(
                  labelText: 'Filter by Hostel',
                  prefixIcon: Icon(Icons.apartment_rounded),
                ),
                items: [
                  const DropdownMenuItem(
                    value: 'ALL',
                    child: Text('All Hostels (Institution-wide)'),
                  ),
                  ...hostels.map(
                    (h) => DropdownMenuItem(
                      value: h.hostelId,
                      child: Text(h.hostelName),
                    ),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedHostelId = val);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildCategoryChartCard(context, sortedCategories),
          const SizedBox(height: 16),
          _buildPriorityBreakdownCard(context, filteredComplaints),
          const SizedBox(height: 20),
          Text(
            'Complaint Log (${filteredComplaints.length})',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          if (filteredComplaints.isEmpty)
            const EmptyState(
              title: 'No Complaints Recorded',
              message: 'No complaints exist for the selected scope.',
              icon: Icons.analytics_outlined,
            )
          else
            ...filteredComplaints.take(25).map(
                  (c) => ComplaintCard(
                    complaint: c,
                    showHostelName: true,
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

  Widget _buildCategoryChartCard(
    BuildContext context,
    List<MapEntry<String, int>> categories,
  ) {
    final topCategories = categories.take(6).toList();
    final hasData = topCategories.any((e) => e.value > 0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Complaints by Category',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            if (!hasData)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No complaints recorded yet for category breakdown.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ),
              )
            else
              SizedBox(
                height: 200,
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
                          reservedSize: 32,
                          getTitlesWidget: (val, meta) {
                            final idx = val.toInt();
                            if (idx < 0 || idx >= topCategories.length) {
                              return const SizedBox.shrink();
                            }
                            final name = topCategories[idx].key;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                name.length > 7
                                    ? '${name.substring(0, 6)}…'
                                    : name,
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
                    barGroups: List.generate(topCategories.length, (i) {
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: topCategories[i].value.toDouble(),
                            color: AppColors.secondaryTeal,
                            width: 18,
                            borderRadius: BorderRadius.circular(5),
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

  Widget _buildPriorityBreakdownCard(
    BuildContext context,
    List<ComplaintModel> complaints,
  ) {
    final total = complaints.isEmpty ? 1 : complaints.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Priority Breakdown',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            ...AppConstants.complaintPriorities.map((priority) {
              final count =
                  complaints.where((c) => c.priority == priority).length;
              final ratio = complaints.isEmpty ? 0.0 : count / total;
              final color = switch (priority) {
                AppConstants.priorityUrgent => AppColors.priorityUrgent,
                AppConstants.priorityHigh => AppColors.priorityHigh,
                AppConstants.priorityMedium => AppColors.priorityMedium,
                _ => AppColors.priorityLow,
              };
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          priority,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '$count',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 8,
                        backgroundColor: AppColors.surfaceVariant,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
