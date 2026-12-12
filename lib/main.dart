import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase cleanly; if google-services.json / firebase_options.dart
  // is not yet added, the app still starts and displays a setup notice on LoginScreen.
  // Once you run `flutterfire configure`, import `firebase_options.dart` and pass:
  //   options: DefaultFirebaseOptions.currentPlatform
  bool firebaseInitialized = false;
  try {
    await Firebase.initializeApp();
    firebaseInitialized = Firebase.apps.isNotEmpty;
  } catch (e) {
    debugPrint('Firebase initialization skipped or incomplete: $e');
  }

  runApp(
    HostelCareApp(firebaseReadyOverride: firebaseInitialized),
  );
}
