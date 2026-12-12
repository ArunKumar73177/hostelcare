import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/hostel_model.dart';
import '../models/user_model.dart';

/// Shared Firestore lookups for hostels and staff/student profiles.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Streams all hostels ordered alphabetically by name.
  Stream<List<HostelModel>> streamHostels() {
    return _firestore
        .collection(AppConstants.hostelsCollection)
        .orderBy('hostelName')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => HostelModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Fetches a single hostel document by ID.
  Future<HostelModel?> getHostelById(String hostelId) async {
    if (hostelId.trim().isEmpty) return null;
    final doc = await _firestore
        .collection(AppConstants.hostelsCollection)
        .doc(hostelId)
        .get();
    if (!doc.exists) return null;
    return HostelModel.fromFirestore(doc);
  }

  /// Fetches a user profile document by Firebase UID.
  Future<UserModel?> getUserById(String uid) async {
    if (uid.trim().isEmpty) return null;
    final doc = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  /// Finds the active Assistant Warden assigned to a given hostel.
  Future<UserModel?> getAssistantWardenForHostel(String hostelId) async {
    if (hostelId.trim().isEmpty) return null;

    // First check the hostel's assistantWardenId reference if populated.
    final hostel = await getHostelById(hostelId);
    if (hostel?.assistantWardenId != null) {
      final user = await getUserById(hostel!.assistantWardenId!);
      if (user != null && user.isActive) return user;
    }

    // Fallback query by hostelId + role.
    final query = await _firestore
        .collection(AppConstants.usersCollection)
        .where('hostelId', isEqualTo: hostelId)
        .where('role', isEqualTo: AppConstants.roleAssistantWarden)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    return UserModel.fromFirestore(query.docs.first);
  }

  /// Finds the active Warden assigned to a given hostel.
  Future<UserModel?> getWardenForHostel(String hostelId) async {
    if (hostelId.trim().isEmpty) return null;

    final hostel = await getHostelById(hostelId);
    if (hostel?.wardenId != null) {
      final user = await getUserById(hostel!.wardenId!);
      if (user != null && user.isActive) return user;
    }

    final query = await _firestore
        .collection(AppConstants.usersCollection)
        .where('hostelId', isEqualTo: hostelId)
        .where('role', isEqualTo: AppConstants.roleWarden)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    return UserModel.fromFirestore(query.docs.first);
  }

  /// Streams count of active students across the institution (Chief Warden only).
  Stream<int> streamTotalStudentsCount() {
    return _firestore
        .collection(AppConstants.usersCollection)
        .where('role', isEqualTo: AppConstants.roleStudent)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Fetches student count for a specific hostel (Warden / Chief Warden).
  Future<int> getHostelStudentCount(String hostelId) async {
    final agg = await _firestore
        .collection(AppConstants.usersCollection)
        .where('role', isEqualTo: AppConstants.roleStudent)
        .where('hostelId', isEqualTo: hostelId)
        .count()
        .get();
    return agg.count ?? 0;
  }
}
