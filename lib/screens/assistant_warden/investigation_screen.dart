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
import '../../providers/auth_provider.dart';
import '../../providers/complaint_provider.dart';
import '../../services/notification_service.dart';

/// Assistant Warden physical investigation screen for assigned complaints.
class InvestigationScreen extends StatefulWidget {
  const InvestigationScreen({
    super.key,
    required this.complaintId,
  });

  final String complaintId;

  @override
  State<InvestigationScreen> createState() => _InvestigationScreenState();
}

class _InvestigationScreenState extends State<InvestigationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _remarksController = TextEditingController();
  final _picker = ImagePicker();

  String _selectedStatus = AppConstants.statusUnderReview;
  bool _seeded = false;
  XFile? _investigationImageFile;
  Uint8List? _investigationImageBytes;

  static const List<String> _assistantAllowedStatuses = [
    AppConstants.statusUnderReview,
    AppConstants.statusInProgress,
  ];

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  void _seedOnce(ComplaintModel c) {
    if (_seeded) return;
    _seeded = true;
    _remarksController.text = c.investigationRemarks ?? '';
    _selectedStatus = _assistantAllowedStatuses.contains(c.status)
        ? c.status
        : AppConstants.statusUnderReview;
  }

  Future<void> _pickImage(ImageSource source) async {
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
        _investigationImageFile = file;
        _investigationImageBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      NotificationService.showError(context, 'Failed to pick image: $e');
    }
  }

  Future<void> _submitReport(ComplaintModel complaint) async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final assistant = context.read<AuthProvider>().currentUser;
    if (assistant == null) return;

    final provider = context.read<ComplaintProvider>();
    final ok = await provider.updateInvestigation(
      complaint: complaint,
      assistantWarden: assistant,
      newStatus: _selectedStatus,
      investigationRemarks: _remarksController.text,
      investigationImageFile: _investigationImageFile,
    );

    if (!mounted) return;
    if (ok) {
      setState(() {
        _investigationImageFile = null;
        _investigationImageBytes = null;
      });
      NotificationService.showSuccess(
        context,
        'Investigation findings reported to Warden.',
      );
    } else {
      NotificationService.showError(
        context,
        provider.errorMessage ?? 'Could not save investigation report.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ComplaintProvider>();
    final assistant = context.watch<AuthProvider>().currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Complaint Investigation')),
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
              message: 'This complaint record could not be loaded.',
              icon: Icons.find_in_page_outlined,
            );
          }

          _seedOnce(complaint);

          final isAssignedToMe =
              assistant != null && complaint.assignedTo == assistant.uid;
          final isEditable = isAssignedToMe &&
              complaint.status != AppConstants.statusResolved &&
              complaint.status != AppConstants.statusClosed;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSummaryCard(context, complaint),
              if (complaint.imageUrl != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: CloudinaryImageCard(
                      imageUrl: complaint.imageUrl!,
                      caption: 'Reported Issue Photograph',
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
                      caption: 'Submitted Investigation Photograph',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (isEditable)
                _buildInvestigationForm(
                  context,
                  complaint,
                  provider.isSubmitting,
                )
              else
                _buildReadOnlyNotice(complaint.status, isAssignedToMe),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status Timeline',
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

  Widget _buildSummaryCard(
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

  Widget _buildInvestigationForm(
    BuildContext context,
    ComplaintModel complaint,
    bool isSubmitting,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Physical Investigation Report',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.primaryNavy,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Record inspection findings and update task progress for the Warden.',
                style:
                    TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'Progress Status',
                  prefixIcon: Icon(Icons.engineering_outlined),
                ),
                items: _assistantAllowedStatuses
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: isSubmitting
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _selectedStatus = val);
                        }
                      },
              ),
              const SizedBox(height: 14),
              CustomTextField(
                controller: _remarksController,
                label: 'Investigation Findings *',
                hint: 'Describe physical inspection results and action needed...',
                maxLines: 4,
                minLines: 3,
                textInputAction: TextInputAction.newline,
                validator: (val) {
                  if (val == null || val.trim().length < 5) {
                    return 'Please enter investigation remarks (min 5 characters).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Text(
                'Investigation Photo (Optional)',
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
                          : () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Gallery'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isSubmitting
                          ? null
                          : () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Camera'),
                    ),
                  ),
                ],
              ),
              if (_investigationImageBytes != null) ...[
                const SizedBox(height: 10),
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _investigationImageBytes!,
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
                                  _investigationImageFile = null;
                                  _investigationImageBytes = null;
                                });
                              },
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              CustomButton(
                label: 'Submit Findings to Warden',
                icon: Icons.send_rounded,
                backgroundColor: AppColors.secondaryTeal,
                isLoading: isSubmitting,
                onPressed: () => _submitReport(complaint),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReadOnlyNotice(String status, bool isAssignedToMe) {
    final msg = !isAssignedToMe
        ? 'This complaint is not currently assigned to you.'
        : 'This complaint is $status and awaits student confirmation or is already closed.';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.infoLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.info),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              msg,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
