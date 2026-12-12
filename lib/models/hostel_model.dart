import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a hostel record stored in `hostels/{hostelId}`.
class HostelModel {
  const HostelModel({
    required this.hostelId,
    required this.hostelName,
    this.wardenId,
    this.assistantWardenId,
    this.createdAt,
  });

  final String hostelId;
  final String hostelName;
  final String? wardenId;
  final String? assistantWardenId;
  final DateTime? createdAt;

  factory HostelModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return HostelModel.fromMap(doc.id, data);
  }

  factory HostelModel.fromMap(String hostelId, Map<String, dynamic> data) {
    final rawCreatedAt = data['createdAt'];
    DateTime? createdAt;
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      createdAt = rawCreatedAt;
    }

    return HostelModel(
      hostelId: hostelId,
      hostelName: (data['hostelName'] as String? ?? hostelId).trim(),
      wardenId: _nullableString(data['wardenId']),
      assistantWardenId: _nullableString(data['assistantWardenId']),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'hostelName': hostelName,
      'wardenId': wardenId,
      'assistantWardenId': assistantWardenId,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }
}
