import 'package:flutter/material.dart';
import '../routes/role_router.dart';
import '../screens/assistant_warden/assigned_complaints_screen.dart';
import '../screens/assistant_warden/assistant_dashboard.dart';
import '../screens/auth/login_screen.dart';
import '../screens/chief_warden/chief_dashboard.dart';
import '../screens/chief_warden/hostel_overview_screen.dart';
import '../screens/chief_warden/reports_screen.dart';
import '../screens/student/create_complaint_screen.dart';
import '../screens/student/my_complaints_screen.dart';
import '../screens/student/student_dashboard.dart';
import '../screens/student/student_profile_screen.dart';
import '../screens/warden/all_complaints_screen.dart';
import '../screens/warden/warden_dashboard.dart';

/// Centralized named route definitions for HostelCare.
class AppRoutes {
  AppRoutes._();

  static const String root = '/';
  static const String login = '/login';

  // Student
  static const String studentDashboard = '/student';
  static const String createComplaint = '/student/create-complaint';
  static const String myComplaints = '/student/my-complaints';
  static const String studentProfile = '/student/profile';

  // Warden
  static const String wardenDashboard = '/warden';
  static const String wardenAllComplaints = '/warden/complaints';

  // Assistant Warden
  static const String assistantDashboard = '/assistant';
  static const String assistantAssignedComplaints = '/assistant/assigned';

  // Chief Warden
  static const String chiefDashboard = '/chief';
  static const String chiefHostelOverview = '/chief/hostels';
  static const String chiefReports = '/chief/reports';

  static Map<String, WidgetBuilder> get routes => {
        root: (_) => const RoleRouter(),
        login: (_) => const LoginScreen(),
        studentDashboard: (_) => const StudentDashboard(),
        createComplaint: (_) => const CreateComplaintScreen(),
        myComplaints: (_) => const MyComplaintsScreen(),
        studentProfile: (_) => const StudentProfileScreen(),
        wardenDashboard: (_) => const WardenDashboard(),
        wardenAllComplaints: (_) => const AllComplaintsScreen(),
        assistantDashboard: (_) => const AssistantDashboard(),
        assistantAssignedComplaints: (_) => const AssignedComplaintsScreen(),
        chiefDashboard: (_) => const ChiefDashboard(),
        chiefHostelOverview: (_) => const HostelOverviewScreen(),
        chiefReports: (_) => const ReportsScreen(),
      };
}
