import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_widget.dart';
import '../../providers/complaint_provider.dart';
import 'complaint_details_screen.dart';
import 'create_complaint_screen.dart';

/// Filterable and searchable list of all complaints submitted by the student.
class MyComplaintsScreen extends StatefulWidget {
  const MyComplaintsScreen({
    super.key,
    this.initialFilter = 'All',
  });

  final String initialFilter;

  @override
  State<MyComplaintsScreen> createState() => _MyComplaintsScreenState();
}

class _MyComplaintsScreenState extends State<MyComplaintsScreen> {
  final _searchController = TextEditingController();
  late String _selectedFilter;

  static const List<String> _filters = [
    'All',
    'Pending',
    AppConstants.statusInProgress,
    AppConstants.statusResolved,
    AppConstants.statusReopened,
    AppConstants.statusClosed,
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
        _ => c.status == _selectedFilter,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return c.title.toLowerCase().contains(query) ||
          c.category.toLowerCase().contains(query) ||
          c.description.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('My Complaints')),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const CreateComplaintScreen(),
            ),
          );
        },
        child: const Icon(Icons.add_rounded),
      ),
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
                    hintText: 'Search by title, category, or description...',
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
                      final filter = _filters[index];
                      final selected = _selectedFilter == filter;
                      return ChoiceChip(
                        label: Text(filter),
                        selected: selected,
                        selectedColor: AppColors.primaryNavy,
                        labelStyle: TextStyle(
                          color:
                              selected ? Colors.white : AppColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) {
                          setState(() => _selectedFilter = filter);
                        },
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
                ? const LoadingWidget(message: 'Fetching complaints...')
                : filtered.isEmpty
                    ? EmptyState(
                        title: 'No Matching Complaints',
                        message: query.isNotEmpty || _selectedFilter != 'All'
                            ? 'Try changing your search query or status filter.'
                            : 'You have not submitted any complaints yet.',
                        icon: Icons.search_off_rounded,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 84),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return ComplaintCard(
                            complaint: item,
                            showStudentInfo: false,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ComplaintDetailsScreen(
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
