import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/hostel_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

/// Manages authenticated user session, role metadata, and hostel assignment.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthService? authService,
    FirestoreService? firestoreService,
    bool? firebaseReadyOverride,
  })  : _authServiceOverride = authService,
        _firestoreServiceOverride = firestoreService,
        _firebaseReadyOverride = firebaseReadyOverride;

  final AuthService? _authServiceOverride;
  final FirestoreService? _firestoreServiceOverride;
  final bool? _firebaseReadyOverride;

  AuthService? _authService;
  FirestoreService? _firestoreService;

  UserModel? _currentUser;
  HostelModel? _assignedHostel;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  HostelModel? get assignedHostel => _assignedHostel;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;

  bool get isFirebaseReady =>
      _firebaseReadyOverride ?? Firebase.apps.isNotEmpty;

  AuthService get _resolvedAuthService =>
      _authService ??= (_authServiceOverride ?? AuthService());

  FirestoreService get _resolvedFirestoreService =>
      _firestoreService ??= (_firestoreServiceOverride ?? FirestoreService());

  /// Restores any existing Firebase session and loads the user's Firestore profile.
  Future<void> initialize() async {
    if (_isInitialized) return;

    if (!isFirebaseReady) {
      _isInitialized = true;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final user = await _resolvedAuthService.fetchCurrentUserProfile();
      _currentUser = user;
      if (user != null && user.hostelId != null) {
        _assignedHostel =
            await _resolvedFirestoreService.getHostelById(user.hostelId!);
      } else {
        _assignedHostel = null;
      }
    } catch (e) {
      _errorMessage = 'Failed to restore session: $e';
      _currentUser = null;
      _assignedHostel = null;
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Authenticates with Login ID & password, verifies active status & Firestore role.
  Future<bool> signIn({
    required String loginId,
    required String password,
  }) async {
    if (!isFirebaseReady) {
      _errorMessage =
          'Firebase is not configured yet. Follow README.md to connect your Firebase project.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _resolvedAuthService.signInWithLoginId(
        loginId: loginId,
        password: password,
      );
      _currentUser = user;

      if (user.hostelId != null) {
        _assignedHostel =
            await _resolvedFirestoreService.getHostelById(user.hostelId!);
      } else {
        _assignedHostel = null;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _currentUser = null;
      _assignedHostel = null;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Unexpected error during sign in: $e';
      _currentUser = null;
      _assignedHostel = null;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Signs out of Firebase Auth and clears local user state.
  Future<void> signOut() async {
    if (isFirebaseReady) {
      await _resolvedAuthService.signOut();
    }
    _currentUser = null;
    _assignedHostel = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }
}
