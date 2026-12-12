import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_constants.dart';
import '../core/widgets/custom_button.dart';
import '../core/widgets/loading_widget.dart';
import '../providers/auth_provider.dart';
import '../screens/assistant_warden/assistant_dashboard.dart';
import '../screens/auth/login_screen.dart';
import '../screens/chief_warden/chief_dashboard.dart';
import '../screens/student/student_dashboard.dart';
import '../screens/warden/warden_dashboard.dart';

/// Routes authenticated users to their role-specific dashboard based solely on Firestore profile data.
class RoleRouter extends StatelessWidget {
  const RoleRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isInitialized) {
      return const Scaffold(
        body: LoadingWidget(message: 'Starting HostelCare...'),
      );
    }

    final user = auth.currentUser;
    if (user == null) {
      return const LoginScreen();
    }

    switch (user.role) {
      case AppConstants.roleStudent:
        return const StudentDashboard();
      case AppConstants.roleWarden:
        return const WardenDashboard();
      case AppConstants.roleAssistantWarden:
        return const AssistantDashboard();
      case AppConstants.roleChiefWarden:
        return const ChiefDashboard();
      default:
        return Scaffold(
          appBar: AppBar(title: const Text('Access Error')),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Your account has an unrecognized role. Please contact hostel administration.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                CustomButton(
                  label: 'Sign Out',
                  onPressed: () => auth.signOut(),
                ),
              ],
            ),
          ),
        );
    }
  }
}
