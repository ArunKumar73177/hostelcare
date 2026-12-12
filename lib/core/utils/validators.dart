/// Form and input validators used across HostelCare.
class Validators {
  Validators._();

  static final RegExp _loginIdPattern = RegExp(r'^[A-Za-z0-9_-]{3,20}$');

  static String? validateLoginId(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your Login ID';
    }
    if (!_loginIdPattern.hasMatch(trimmed)) {
      return 'Login ID must be 3-20 alphanumeric characters';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? validateCaptcha(String? value, int expectedAnswer) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please solve the math CAPTCHA';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Enter a valid number';
    }
    if (parsed != expectedAnswer) {
      return 'Incorrect CAPTCHA answer. Try again';
    }
    return null;
  }

  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? validateComplaintTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Complaint title is required';
    }
    if (trimmed.length < 5) {
      return 'Title must be at least 5 characters';
    }
    if (trimmed.length > 100) {
      return 'Title must be 100 characters or less';
    }
    return null;
  }

  static String? validateComplaintDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Complaint description is required';
    }
    if (trimmed.length < 10) {
      return 'Please provide at least 10 characters of detail';
    }
    if (trimmed.length > 1000) {
      return 'Description must be 1000 characters or less';
    }
    return null;
  }
}
