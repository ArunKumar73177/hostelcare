import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../providers/auth_provider.dart';
import '../../providers/complaint_provider.dart';
import '../../services/notification_service.dart';

/// Allows a student to file a new hostel maintenance complaint with photo upload.
class CreateComplaintScreen extends StatefulWidget {
  const CreateComplaintScreen({super.key});

  @override
  State<CreateComplaintScreen> createState() => _CreateComplaintScreenState();
}

class _CreateComplaintScreenState extends State<CreateComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();

  String _selectedCategory = AppConstants.complaintCategories.first;
  String _selectedPriority = AppConstants.priorityMedium;
  XFile? _pickedImage;
  Uint8List? _imageBytes;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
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
        _pickedImage = file;
        _imageBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      NotificationService.showError(
        context,
        'Could not access ${source == ImageSource.camera ? 'camera' : 'gallery'}: $e',
      );
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final auth = context.read<AuthProvider>();
    final complaintProvider = context.read<ComplaintProvider>();
    final student = auth.currentUser;
    if (student == null) return;

    final hostelName =
        auth.assignedHostel?.hostelName ?? student.hostelId ?? 'Hostel';

    final createdId = await complaintProvider.submitComplaint(
      student: student,
      hostelName: hostelName,
      title: _titleController.text,
      description: _descriptionController.text,
      category: _selectedCategory,
      priority: _selectedPriority,
      imageFile: _pickedImage,
    );

    if (!mounted) return;

    if (createdId != null) {
      NotificationService.showSuccess(
        context,
        'Complaint submitted successfully!',
      );
      Navigator.of(context).pop();
    } else {
      NotificationService.showError(
        context,
        complaintProvider.errorMessage ?? 'Failed to submit complaint.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context.watch<ComplaintProvider>().isSubmitting;

    return Scaffold(
      appBar: AppBar(title: const Text('New Complaint')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Complaint Details',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppColors.primaryNavy,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: _titleController,
                        label: 'Complaint Title',
                        hint: 'e.g., Ceiling fan not working in Room 204',
                        prefixIcon: Icons.title_rounded,
                        textCapitalization: TextCapitalization.sentences,
                        validator: Validators.validateComplaintTitle,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedCategory,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          prefixIcon: Icon(
                            Icons.category_outlined,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        items: AppConstants.complaintCategories
                            .map(
                              (cat) => DropdownMenuItem(
                                value: cat,
                                child: Text(cat),
                              ),
                            )
                            .toList(),
                        onChanged: isSubmitting
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() => _selectedCategory = val);
                                }
                              },
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Priority Level',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppConstants.complaintPriorities.map((p) {
                          final selected = _selectedPriority == p;
                          return ChoiceChip(
                            label: Text(p),
                            selected: selected,
                            selectedColor: AppColors.primaryNavy,
                            labelStyle: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: isSubmitting
                                ? null
                                : (_) => setState(() => _selectedPriority = p),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: _descriptionController,
                        label: 'Description',
                        hint:
                            'Describe the issue, exact location, and any relevant details...',
                        maxLines: 5,
                        minLines: 3,
                        textInputAction: TextInputAction.newline,
                        textCapitalization: TextCapitalization.sentences,
                        validator: Validators.validateComplaintDescription,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildPhotoCard(context, isSubmitting),
              const SizedBox(height: 22),
              CustomButton(
                label: 'Submit Complaint',
                icon: Icons.send_rounded,
                backgroundColor: AppColors.secondaryTeal,
                isLoading: isSubmitting,
                onPressed: _submit,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoCard(BuildContext context, bool isSubmitting) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.add_a_photo_outlined,
                  color: AppColors.primaryNavy,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Attach Photograph (Optional)',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.primaryNavy,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Photos are uploaded securely via Cloudinary (max 5 MB, JPG/PNG/WEBP).',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 14),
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
                const SizedBox(width: 12),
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
            if (_imageBytes != null) ...[
              const SizedBox(height: 14),
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      _imageBytes!,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.65),
                      ),
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: isSubmitting
                          ? null
                          : () {
                              setState(() {
                                _pickedImage = null;
                                _imageBytes = null;
                              });
                            },
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
