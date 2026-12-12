import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_strings.dart';
import '../models/user_model.dart';

/// Custom exception for authentication and authorization errors.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Handles Firebase Authentication and Firestore user profile retrieval.
class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentFirebaseUser => _auth.currentUser;

  /// Signs in using a custom Login ID mapped deterministically to an internal email.
  Future<UserModel> signInWithLoginId({
    required String loginId,
    required String password,
  }) async {
    final internalEmail = AppConstants.loginIdToEmail(loginId);

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: internalEmail,
        password: password,
      );

      final uid = credential.user?.uid;
      if (uid == null) {
        throw const AuthException('Authentication failed. Please try again.');
      }

      return await _loadVerifiedProfile(uid);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e));
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Sign in failed: $e');
    }
  }

  /// Fetches the currently signed-in user's Firestore profile if active.
  Future<UserModel?> fetchCurrentUserProfile() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;

    try {
      return await _loadVerifiedProfile(firebaseUser.uid);
    } on AuthException {
      return null;
    }
  }

  Future<UserModel> _loadVerifiedProfile(String uid) async {
    final doc = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .get();

    if (!doc.exists) {
      await _auth.signOut();
      throw const AuthException(AppStrings.missingProfileError);
    }

    final user = UserModel.fromFirestore(doc);

    if (!user.isActive) {
      await _auth.signOut();
      throw const AuthException(AppStrings.inactiveAccountError);
    }

    if (!_isSupportedRole(user.role)) {
      await _auth.signOut();
      throw const AuthException(
        'Invalid role assigned to account. Contact administration.',
      );
    }

    return user;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  static bool _isSupportedRole(String role) {
    return role == AppConstants.roleStudent ||
        role == AppConstants.roleWarden ||
        role == AppConstants.roleAssistantWarden ||
        role == AppConstants.roleChiefWarden;
  }

  static String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Invalid Login ID or password.';
      case 'user-disabled':
        return AppStrings.inactiveAccountError;
      case 'too-many-requests':
        return 'Too many failed attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      case 'invalid-email':
        return 'Invalid Login ID format.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
