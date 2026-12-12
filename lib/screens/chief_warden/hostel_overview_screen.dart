import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../models/complaint_model.dart';
import '../../models/hostel_model.dart';
import '../../providers/complaint_provider.dart';
import 'hostel_details_screen.dart';

/// Lists all hostels with pending/in-progress/resolved/closed counts and sorting.
class HostelOverviewScreen extends StatefulWidget {
  const HostelOverviewScreen({super.key});

  @override
  State<HostelOverviewScreen> createState() => _HostelOverviewScreenState();
}

class _HostelOverviewScreenState extends State<HostelOverviewScreen> {
  final _searchController = TextEditingController();
  bool _sortByHighPending = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ComplaintProvider>();
    final query = _searchController.text.trim().toLowerCase();

    final hostels = provider.hostels.where((h) {
      if (query.isEmpty) return true;
      return h.hostelName.toLowerCase().contains(query) ||
          h.hostelId.toLowerCase().contains(query);
    }).toList();

    final byHostel = <String, List<ComplaintModel>>{};
    for (final c in provider.complaints) {
      byHostel.putIfAbsent(c.hostelId, () => []).add(c);
    }

    hostels.sort((a, b) {
      if (_sortByHighPending) {
        final aPending =
            (byHostel[a.hostelId] ?? const []).where((c) => c.isPending).length;
        final bPending =
            (byHostel[b.hostelId] ?? const []).where((c) => c.isPending).length;
        return bPending.compareTo(aPending);
      }
      return a.hostelName.compareTo(b.hostelName);
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Hostels'),
        actions: [
          IconButton(
            tooltip: _sortByHighPending
                ? 'Sorting by High Pending'
                : 'Sorting Alphabetically',
            icon: Icon(
              _sortByHighPending
                  ? Icons.warning_amber_rounded
                  : Icons.sort_by_alpha_rounded,
            ),
            onPressed: () {
              setState(() => _sortByHighPending = !_sortByHighPending);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search hostels...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: hostels.isEmpty
                ? const EmptyState(
                    title: 'No Hostels Found',
                    message: 'No hostel records match your search.',
                    icon: Icons.apartment_outlined,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: hostels.length,
                    itemBuilder: (context, index) {
                      final hostel = hostels[index];
                      final list = byHostel[hostel.hostelId] ?? const [];
                      return _HostelOverviewCard(
                        hostel: hostel,
                        complaints: list,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  HostelDetailsScreen(hostel: hostel),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _HostelOverviewCard extends StatelessWidget {
  const _HostelOverviewCard({
    required this.hostel,
    required this.complaints,
    required this.onTap,
  });

  final HostelModel hostel;
  final List<ComplaintModel> complaints;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pending = complaints.where((c) => c.isPending).length;
    final inProgress = complaints.where((c) => c.isInProgress).length;
    final resolved = complaints.where((c) => c.isResolved).length;
    final closed = complaints.where((c) => c.isClosed).length;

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
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.apartment_rounded,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hostel.hostelName,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: AppColors.primaryNavy,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        Text(
                          'ID: ${hostel.hostelId} • ${complaints.length} Total Complaints',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (pending >= 3)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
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
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _CountColumn('Pending', pending, AppColors.statusSubmitted),
                  _CountColumn(
                    'In Progress',
                    inProgress,
                    AppColors.statusInProgress,
                  ),
                  _CountColumn('Resolved', resolved, AppColors.secondaryTeal),
                  _CountColumn('Closed', closed, AppColors.statusClosed),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountColumn extends StatelessWidget {
  const _CountColumn(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
