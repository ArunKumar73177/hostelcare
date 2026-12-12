import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_strings.dart';
import '../providers/auth_provider.dart';
import '../providers/complaint_provider.dart';
import 'app_routes.dart';
import 'app_theme.dart';

/// Root widget configuring Providers, Material 3 theme, and RoleRouter navigation.
class HostelCareApp extends StatelessWidget {
  const HostelCareApp({
    super.key,
    this.firebaseReadyOverride,
  });

  final bool? firebaseReadyOverride;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(
            firebaseReadyOverride: firebaseReadyOverride,
          )..initialize(),
        ),
        ChangeNotifierProvider<ComplaintProvider>(
          create: (_) => ComplaintProvider(),
        ),
      ],
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: AppRoutes.root,
        routes: AppRoutes.routes,
      ),
    );
  }
}
