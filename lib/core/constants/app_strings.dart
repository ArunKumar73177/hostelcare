/// Centralized user-facing strings for HostelCare.
class AppStrings {
  AppStrings._();

  static const String appName = 'HostelCare';
  static const String appSubtitle =
      'Hostel Complaint & Maintenance Management System';
  static const String institutionTagline = 'Campus Residential Services';

  // Login
  static const String loginTitle = 'Sign In to HostelCare';
  static const String loginSubtitle =
      'Use your institutional Login ID provided by hostel administration.';
  static const String loginIdLabel = 'Login ID';
  static const String loginIdHint = 'e.g. STU001, WAR001, ASW001, CHW001';
  static const String passwordLabel = 'Password';
  static const String passwordHint = 'Enter your password';
  static const String captchaLabel = 'Security Verification';
  static const String captchaHint = 'Enter answer';
  static const String signIn = 'Sign In';
  static const String noPublicSignupNote =
      'Accounts are provisioned by hostel administration. Contact your hostel office if you cannot sign in.';

  // Errors & Empty States
  static const String genericError =
      'Something went wrong. Please try again.';
  static const String inactiveAccountError =
      'Your account is currently inactive. Please contact the Chief Warden or system administrator.';
  static const String missingProfileError =
      'User profile not found in Firestore. Please contact administration.';
  static const String firebaseNotConfiguredTitle =
      'Firebase Setup Required';
  static const String firebaseNotConfiguredMessage =
      'Firebase has not been initialized for this build. Follow README.md to add google-services.json / firebase_options.dart.';

  // Logout
  static const String logout = 'Logout';
  static const String logoutConfirmTitle = 'Confirm Logout';
  static const String logoutConfirmMessage =
      'Are you sure you want to sign out of HostelCare?';
}
