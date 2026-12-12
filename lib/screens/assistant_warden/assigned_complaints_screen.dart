import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_widget.dart';
import '../../providers/complaint_provider.dart';
import 'investigation_screen.dart';

/// Filterable list of complaints assigned to the Assistant Warden.
class AssignedComplaintsScreen extends StatefulWidget {
  const AssignedComplaintsScreen({
    super.key,
    this.initialFilter = 'All',
  });

  final String initialFilter;

  @override
  State<AssignedComplaintsScreen> createState() =>
      _AssignedComplaintsScreenState();
}

class _AssignedComplaintsScreenState extends State<AssignedComplaintsScreen> {
  final _searchController = TextEditingController();
  late String _selectedFilter;

  static const List<String> _filters = [
    'All',
    'Pending',
    AppConstants.statusInProgress,
    'Completed',
  ];

  @override
  void initState() {
    super.initState();
    _selectedFilter = _filters.contains(widget.initialFilter)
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
      final matchesFilter = switch (_selectedFilter) {
        'All' => true,
        'Pending' => c.isPending,
        'Completed' => c.isResolved || c.isClosed,
        _ => c.status == _selectedFilter,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return c.title.toLowerCase().contains(query) ||
          c.studentName.toLowerCase().contains(query) ||
          (c.roomNumber?.toLowerCase().contains(query) ?? false) ||
          c.category.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Assigned Investigations')),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search assigned complaints...',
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
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final f = _filters[index];
                      final selected = _selectedFilter == f;
                      return ChoiceChip(
                        label: Text(f),
                        selected: selected,
                        selectedColor: AppColors.primaryNavy,
                        labelStyle: TextStyle(
                          color:
                              selected ? Colors.white : AppColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _selectedFilter = f),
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
                ? const LoadingWidget(message: 'Loading assigned complaints...')
                : filtered.isEmpty
                    ? const EmptyState(
                        title: 'No Assigned Tasks',
                        message:
                            'No assigned complaints match your current filter.',
                        icon: Icons.assignment_turned_in_outlined,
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
                                  builder: (_) => InvestigationScreen(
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
