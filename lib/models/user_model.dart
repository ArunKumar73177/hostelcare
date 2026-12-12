import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an authenticated HostelCare user profile stored in `users/{uid}`.
class UserModel {
  const UserModel({
    required this.uid,
    required this.loginId,
    required this.name,
    required this.email,
    required this.role,
    this.hostelId,
    this.roomNumber,
    required this.isActive,
    this.createdAt,
  });

  final String uid;
  final String loginId;
  final String name;
  final String email;
  final String role;
  final String? hostelId;
  final String? roomNumber;
  final bool isActive;
  final DateTime? createdAt;

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserModel.fromMap(doc.id, data);
  }

  factory UserModel.fromMap(String uid, Map<String, dynamic> data) {
    final rawCreatedAt = data['createdAt'];
    DateTime? createdAt;
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      createdAt = rawCreatedAt;
    }

    return UserModel(
      uid: uid,
      loginId: (data['loginId'] as String? ?? '').trim(),
      name: (data['name'] as String? ?? 'User').trim(),
      email: (data['email'] as String? ?? '').trim(),
      role: _normalizeRole(data['role'] as String? ?? ''),
      hostelId: _nullableString(data['hostelId']),
      roomNumber: _nullableString(data['roomNumber']),
      isActive: data['isActive'] as bool? ?? false,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'loginId': loginId,
      'name': name,
      'email': email,
      'role': role,
      'hostelId': hostelId,
      'roomNumber': roomNumber,
      'isActive': isActive,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  static String _normalizeRole(String raw) {
    return raw.trim().toLowerCase().replaceAll(' ', '_');
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }
}
