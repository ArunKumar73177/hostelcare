/// Core constants, enums, roles, statuses, and external service configuration.
class AppConstants {
  AppConstants._();

  // Internal Email Domain for Login ID Mapping
  static const String internalEmailDomain = 'hostelcare.app';

  // Firestore Collection Names
  static const String usersCollection = 'users';
  static const String hostelsCollection = 'hostels';
  static const String complaintsCollection = 'complaints';
  static const String complaintHistoryCollection = 'complaint_history';

  // Cloudinary Configuration (Unsigned Upload Preset Only — NEVER put API Secret here)
  // Override via: flutter run --dart-define=CLOUDINARY_CLOUD_NAME=... --dart-define=CLOUDINARY_UPLOAD_PRESET=...
  static const String cloudinaryCloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'YOUR_CLOUD_NAME',
  );
  static const String cloudinaryUploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: 'hostelcare_unsigned',
  );
  static const String cloudinaryUploadFolder = 'hostelcare/complaints';
  static const int maxImageBytes = 5 * 1024 * 1024; // 5 MB limit
  static const List<String> allowedImageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  // User Roles
  static const String roleStudent = 'student';
  static const String roleWarden = 'warden';
  static const String roleAssistantWarden = 'assistant_warden';
  static const String roleChiefWarden = 'chief_warden';

  // Complaint Statuses
  static const String statusSubmitted = 'Submitted';
  static const String statusUnderReview = 'Under Review';
  static const String statusVerified = 'Verified';
  static const String statusInProgress = 'In Progress';
  static const String statusResolved = 'Resolved';
  static const String statusReopened = 'Reopened';
  static const String statusClosed = 'Closed';

  static const List<String> allStatuses = [
    statusSubmitted,
    statusUnderReview,
    statusVerified,
    statusInProgress,
    statusResolved,
    statusReopened,
    statusClosed,
  ];

  static const List<String> pendingStatuses = [
    statusSubmitted,
    statusUnderReview,
    statusVerified,
    statusReopened,
  ];

  // Complaint Categories
  static const List<String> complaintCategories = [
    'Electricity',
    'Water Supply',
    'Plumbing',
    'Cleaning',
    'Wi-Fi',
    'Furniture',
    'Washroom',
    'Security',
    'Other',
  ];

  // Complaint Priorities
  static const String priorityLow = 'Low';
  static const String priorityMedium = 'Medium';
  static const String priorityHigh = 'High';
  static const String priorityUrgent = 'Urgent';

  static const List<String> complaintPriorities = [
    priorityLow,
    priorityMedium,
    priorityHigh,
    priorityUrgent,
  ];

  // Default Example Hostels (used for seeding/reference)
  static const List<String> defaultHostelNames = [
    'Aryabhatt Hostel',
    'Raman Hostel',
    'Tagore Hostel',
    'Nehru Hostel',
    'Vivekananda Hostel',
  ];

  /// Converts a custom Login ID (e.g., STU001) to the deterministic internal email.
  static String loginIdToEmail(String loginId) {
    final normalized = loginId.trim().toLowerCase();
    return '$normalized@$internalEmailDomain';
  }

  /// Formats role code into a human-readable label.
  static String roleDisplayName(String role) {
    switch (role) {
      case roleStudent:
        return 'Student';
      case roleWarden:
        return 'Warden';
      case roleAssistantWarden:
        return 'Assistant Warden';
      case roleChiefWarden:
        return 'Chief Warden';
      default:
        return role;
    }
  }
}
