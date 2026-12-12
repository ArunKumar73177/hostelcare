import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_widget.dart';
import '../../providers/complaint_provider.dart';
import 'complaint_review_screen.dart';

/// Filterable and searchable listing of all complaints in the Warden's hostel.
class AllComplaintsScreen extends StatefulWidget {
  const AllComplaintsScreen({
    super.key,
    this.initialFilter = 'All',
  });

  final String initialFilter;

  @override
  State<AllComplaintsScreen> createState() => _AllComplaintsScreenState();
}

class _AllComplaintsScreenState extends State<AllComplaintsScreen> {
  final _searchController = TextEditingController();
  late String _selectedStatus;
  String _selectedPriority = 'All';

  static const List<String> _statusFilters = [
    'All',
    ...AppConstants.allStatuses,
  ];

  static const List<String> _priorityFilters = [
    'All',
    ...AppConstants.complaintPriorities,
  ];

  @override
  void initState() {
    super.initState();
    _selectedStatus = _statusFilters.contains(widget.initialFilter)
        ? widget.initialFilter
        : 'All';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ComplaintProvider>();
    final query = _searchController.text.trim().toLowerCase();

    final filtered = provider.complaints.where((c) {
      if (_selectedStatus != 'All' && c.status != _selectedStatus) {
        return false;
      }
      if (_selectedPriority != 'All' && c.priority != _selectedPriority) {
        return false;
      }
      if (query.isEmpty) return true;
      return c.title.toLowerCase().contains(query) ||
          c.studentName.toLowerCase().contains(query) ||
          (c.roomNumber?.toLowerCase().contains(query) ?? false) ||
          c.category.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Hostel Complaints')),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search title, student, room, category...',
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
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: 'Filter by Priority',
                      icon: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: _selectedPriority == 'All'
                              ? AppColors.surfaceVariant
                              : AppColors.primaryNavy.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Icon(
                          Icons.flag_outlined,
                          color: _selectedPriority == 'All'
                              ? AppColors.textSecondary
                              : AppColors.primaryNavy,
                        ),
                      ),
                      onSelected: (val) =>
                          setState(() => _selectedPriority = val),
                      itemBuilder: (_) => _priorityFilters
                          .map(
                            (p) => CheckedPopupMenuItem<String>(
                              value: p,
                              checked: _selectedPriority == p,
                              child: Text('Priority: $p'),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _statusFilters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final status = _statusFilters[index];
                      final selected = _selectedStatus == status;
                      return ChoiceChip(
                        label: Text(status),
                        selected: selected,
                        selectedColor: AppColors.primaryNavy,
                        labelStyle: TextStyle(
                          color:
                              selected ? Colors.white : AppColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedStatus = status),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: provider.isLoading && provider.complaints.isEmpty
                ? const LoadingWidget(message: 'Loading complaints...')
                : filtered.isEmpty
                    ? const EmptyState(
                        title: 'No Matching Complaints',
                        message:
                            'No complaints match your active search or filters.',
                        icon: Icons.filter_alt_off_outlined,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return ComplaintCard(
                            complaint: item,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ComplaintReviewScreen(
                                    complaintId: item.complaintId,
                                  ),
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
