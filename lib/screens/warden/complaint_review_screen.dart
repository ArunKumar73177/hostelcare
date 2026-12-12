import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/dashboard_widgets.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/complaint_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaint_provider.dart';
import '../../services/notification_service.dart';

/// Warden review screen to investigate, verify, assign Assistant Warden, update progress, and mark Resolved.
class ComplaintReviewScreen extends StatefulWidget {
  const ComplaintReviewScreen({
    super.key,
    required this.complaintId,
  });

  final String complaintId;

  @override
  State<ComplaintReviewScreen> createState() => _ComplaintReviewScreenState();
}

class _ComplaintReviewScreenState extends State<ComplaintReviewScreen> {
  final _investigationController = TextEditingController();
  final _resolutionController = TextEditingController();
  final _auditNoteController = TextEditingController();
  final _picker = ImagePicker();

  String? _selectedStatus;
  String? _selectedPriority;
  bool _assignToAssistant = false;
  UserModel? _hostelAssistantWarden;
  bool _loadingAssistant = false;
  bool _formSeeded = false;

  XFile? _resolutionImageFile;
  Uint8List? _resolutionImageBytes;

  // Warden can transition across active workflow states, but NEVER Closed.
  static const List<String> _wardenAllowedStatuses = [
    AppConstants.statusSubmitted,
    AppConstants.statusUnderReview,
    AppConstants.statusVerified,
    AppConstants.statusInProgress,
    AppConstants.statusResolved,
    AppConstants.statusReopened,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAssistantWarden());
  }

  @override
  void dispose() {
    _investigationController.dispose();
    _resolutionController.dispose();
    _auditNoteController.dispose();
    super.dispose();
  }

  Future<void> _loadAssistantWarden() async {
    final warden = context.read<AuthProvider>().currentUser;
    if (warden?.hostelId == null) return;
    setState(() => _loadingAssistant = true);
    final assistant = await context
        .read<ComplaintProvider>()
        .findAssistantWardenForHostel(warden!.hostelId!);
    if (!mounted) return;
    setState(() {
      _hostelAssistantWarden = assistant;
      _loadingAssistant = false;
    });
  }

  void _seedFormOnce(ComplaintModel c) {
    if (_formSeeded) return;
    _formSeeded = true;
    _selectedStatus =
        _wardenAllowedStatuses.contains(c.status) ? c.status : c.status;
    _selectedPriority = c.priority;
    _assignToAssistant = c.assignedTo != null && c.assignedTo!.isNotEmpty;
    _investigationController.text = c.investigationRemarks ?? '';
    _resolutionController.text = c.resolutionRemarks ?? '';
  }

  Future<void> _pickResolutionImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _resolutionImageFile = file;
        _resolutionImageBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      NotificationService.showError(context, 'Could not pick image: $e');
    }
  }

  Future<void> _saveUpdate(ComplaintModel complaint) async {
    FocusScope.of(context).unfocus();
    final warden = context.read<AuthProvider>().currentUser;
    if (warden == null) return;

    final targetStatus = _selectedStatus ?? complaint.status;
    final targetPriority = _selectedPriority ?? complaint.priority;

    if (targetStatus == AppConstants.statusResolved &&
        _resolutionController.text.trim().isEmpty) {
      NotificationService.showError(
        context,
        'Please enter resolution remarks before marking as Resolved.',
      );
      return;
    }

    String? assignedToUid = complaint.assignedTo;
    String? assignedToName = complaint.assignedToName;
    if (_assignToAssistant) {
      if (_hostelAssistantWarden != null) {
        assignedToUid = _hostelAssistantWarden!.uid;
        assignedToName = _hostelAssistantWarden!.name;
      } else if (assignedToUid == null) {
        NotificationService.showError(
          context,
          'No active Assistant Warden found for this hostel.',
        );
        return;
      }
    } else {
      assignedToUid = '';
      assignedToName = '';
    }

    final defaultNote = _buildAutoAuditNote(
      oldStatus: complaint.status,
      newStatus: targetStatus,
      assignedName: _assignToAssistant ? assignedToName : null,
    );

    final provider = context.read<ComplaintProvider>();
    final ok = await provider.updateByWarden(
      complaint: complaint,
      warden: warden,
      newStatus: targetStatus,
      newPriority: targetPriority,
      assignedTo: assignedToUid,
      assignedToName: assignedToName,
      investigationRemarks: _investigationController.text,
      resolutionRemarks: _resolutionController.text,
      resolutionImageFile: _resolutionImageFile,
      historyRemarks: _auditNoteController.text.trim().isNotEmpty
          ? _auditNoteController.text.trim()
          : defaultNote,
    );

    if (!mounted) return;
    if (ok) {
      setState(() {
        _resolutionImageFile = null;
        _resolutionImageBytes = null;
        _auditNoteController.clear();
      });
      NotificationService.showSuccess(
        context,
        targetStatus == AppConstants.statusResolved
            ? 'Marked Resolved. Awaiting student confirmation.'
            : 'Complaint updated successfully.',
      );
    } else {
      NotificationService.showError(
        context,
        provider.errorMessage ?? 'Failed to update complaint.',
      );
    }
  }

  String _buildAutoAuditNote({
    required String oldStatus,
    required String newStatus,
    String? assignedName,
  }) {
    if (newStatus == AppConstants.statusResolved) {
      return 'Warden submitted resolution (awaiting student confirmation).';
    }
    if (assignedName != null && oldStatus == newStatus) {
      return 'Assigned to Assistant Warden $assignedName.';
    }
    if (oldStatus != newStatus) {
      return 'Status updated from $oldStatus to $newStatus by Warden.';
    }
    return 'Complaint review details updated by Warden.';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ComplaintProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Review Complaint')),
      body: StreamBuilder<ComplaintModel?>(
        stream: provider.watchComplaint(widget.complaintId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading complaint...');
          }
          final complaint = snapshot.data;
          if (complaint == null) {
            return const EmptyState(
              title: 'Complaint Not Found',
              message: 'This complaint record could not be found.',
              icon: Icons.find_in_page_outlined,
            );
          }

          _seedFormOnce(complaint);
          final isClosed = complaint.status == AppConstants.statusClosed;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildComplaintSummary(context, complaint),
              if (complaint.imageUrl != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: CloudinaryImageCard(
                      imageUrl: complaint.imageUrl!,
                      caption: 'Student Reported Photograph',
                    ),
                  ),
                ),
              ],
              if (complaint.investigationImage != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: CloudinaryImageCard(
                      imageUrl: complaint.investigationImage!,
                      caption: 'Assistant Warden Investigation Photograph',
                    ),
                  ),
                ),
              ],
              if (complaint.resolutionImage != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: CloudinaryImageCard(
                      imageUrl: complaint.resolutionImage!,
                      caption: 'Current Resolution Photograph',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (isClosed)
                _buildClosedNotice(context)
              else
                _buildWardenActionPanel(
                  context,
                  complaint,
                  provider.isSubmitting,
                ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Complaint Audit History',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: AppColors.primaryNavy,
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                      const SizedBox(height: 14),
                      StreamBuilder<List<ComplaintHistoryModel>>(
                        stream:
                            provider.watchComplaintHistory(widget.complaintId),
                        builder: (context, histSnap) {
                          return ComplaintHistoryTimeline(
                            history: histSnap.data ?? const [],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _buildComplaintSummary(
    BuildContext context,
    ComplaintModel complaint,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                StatusBadge(label: complaint.status),
                StatusBadge(label: complaint.priority, isPriority: true),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              complaint.title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              complaint.description,
              style: const TextStyle(
                color: AppColors.textPrimary,
                height: 1.45,
              ),
            ),
            const Divider(height: 24),
            Text(
              'Student: ${complaint.studentName}'
              '${complaint.roomNumber != null ? ' • Room ${complaint.roomNumber}' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Category: ${complaint.category} • Filed ${DateFormatter.formatDateTime(complaint.createdAt)}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClosedNotice(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.statusClosedBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.statusClosed.withValues(alpha: 0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_outline_rounded, color: AppColors.statusClosed),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'This complaint has been verified and closed by the student. No further updates are permitted.',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWardenActionPanel(
    BuildContext context,
    ComplaintModel complaint,
    bool isSubmitting,
  ) {
    final currentStatusValue =
        _wardenAllowedStatuses.contains(_selectedStatus)
            ? _selectedStatus!
            : AppConstants.statusUnderReview;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Warden Action & Resolution',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryNavy,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Note: Only the student can perform final closure after you mark a complaint Resolved.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: currentStatusValue,
              decoration: const InputDecoration(
                labelText: 'Update Status',
                prefixIcon: Icon(Icons.sync_alt_rounded),
              ),
              items: _wardenAllowedStatuses
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Text(
                        s == AppConstants.statusResolved
                            ? 'Resolved (Awaiting Student Confirmation)'
                            : s,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: isSubmitting
                  ? null
                  : (val) => setState(() => _selectedStatus = val),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedPriority ?? complaint.priority,
              decoration: const InputDecoration(
                labelText: 'Priority',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: AppConstants.complaintPriorities
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: isSubmitting
                  ? null
                  : (val) => setState(() => _selectedPriority = val),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Assign to Assistant Warden',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(
                  _loadingAssistant
                      ? 'Checking hostel Assistant Warden...'
                      : _hostelAssistantWarden != null
                          ? '${_hostelAssistantWarden!.name} (${_hostelAssistantWarden!.loginId})'
                          : (complaint.assignedToName ??
                              'No active Assistant Warden configured for hostel'),
                  style: const TextStyle(fontSize: 12.5),
                ),
                value: _assignToAssistant,
                onChanged: isSubmitting
                    ? null
                    : (val) => setState(() => _assignToAssistant = val),
              ),
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _investigationController,
              label: 'Investigation Remarks',
              hint: 'Notes from verification or inspection...',
              maxLines: 3,
              minLines: 2,
              textInputAction: TextInputAction.newline,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _resolutionController,
              label: 'Resolution Remarks',
              hint: 'Details of maintenance work completed...',
              maxLines: 3,
              minLines: 2,
              textInputAction: TextInputAction.newline,
            ),
            const SizedBox(height: 14),
            Text(
              'Resolution Photograph (Optional)',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isSubmitting
                        ? null
                        : () => _pickResolutionImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Gallery'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isSubmitting
                        ? null
                        : () => _pickResolutionImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('Camera'),
                  ),
                ),
              ],
            ),
            if (_resolutionImageBytes != null) ...[
              const SizedBox(height: 10),
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      _resolutionImageBytes!,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.6),
                      ),
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: isSubmitting
                          ? null
                          : () {
                              setState(() {
                                _resolutionImageFile = null;
                                _resolutionImageBytes = null;
                              });
                            },
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            CustomTextField(
              controller: _auditNoteController,
              label: 'Timeline Update Note (Optional)',
              hint: 'Summary message for complaint history...',
              maxLines: 2,
            ),
            const SizedBox(height: 18),
            CustomButton(
              label: 'Save Warden Update',
              icon: Icons.save_outlined,
              backgroundColor: AppColors.secondaryTeal,
              isLoading: isSubmitting,
              onPressed: () => _saveUpdate(complaint),
            ),
          ],
        ),
      ),
    );
  }
}
