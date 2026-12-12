import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';

/// Represents a hostel maintenance complaint stored in `complaints/{complaintId}`.
class ComplaintModel {
  const ComplaintModel({
    required this.complaintId,
    required this.studentId,
    required this.studentName,
    this.roomNumber,
    required this.hostelId,
    this.hostelName,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    this.imageUrl,
    required this.status,
    this.assignedTo,
    this.assignedToName,
    this.investigationRemarks,
    this.investigationImage,
    this.resolutionRemarks,
    this.resolutionImage,
    this.createdAt,
    this.updatedAt,
  });

  final String complaintId;
  final String studentId;
  final String studentName;
  final String? roomNumber;
  final String hostelId;
  final String? hostelName;
  final String title;
  final String description;
  final String category;
  final String priority;
  final String? imageUrl;
  final String status;
  final String? assignedTo;
  final String? assignedToName;
  final String? investigationRemarks;
  final String? investigationImage;
  final String? resolutionRemarks;
  final String? resolutionImage;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isPending =>
      AppConstants.pendingStatuses.contains(status);

  bool get isInProgress => status == AppConstants.statusInProgress;
  bool get isResolved => status == AppConstants.statusResolved;
  bool get isClosed => status == AppConstants.statusClosed;
  bool get isReopened => status == AppConstants.statusReopened;

  factory ComplaintModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return ComplaintModel.fromMap(doc.id, data);
  }

  factory ComplaintModel.fromMap(
    String complaintId,
    Map<String, dynamic> data,
  ) {
    return ComplaintModel(
      complaintId: complaintId,
      studentId: (data['studentId'] as String? ?? '').trim(),
      studentName: (data['studentName'] as String? ?? 'Student').trim(),
      roomNumber: _nullableString(data['roomNumber']),
      hostelId: (data['hostelId'] as String? ?? '').trim(),
      hostelName: _nullableString(data['hostelName']),
      title: (data['title'] as String? ?? '').trim(),
      description: (data['description'] as String? ?? '').trim(),
      category: (data['category'] as String? ?? 'Other').trim(),
      priority:
          (data['priority'] as String? ?? AppConstants.priorityMedium).trim(),
      imageUrl: _nullableString(data['imageUrl']),
      status:
          (data['status'] as String? ?? AppConstants.statusSubmitted).trim(),
      assignedTo: _nullableString(data['assignedTo']),
      assignedToName: _nullableString(data['assignedToName']),
      investigationRemarks: _nullableString(data['investigationRemarks']),
      investigationImage: _nullableString(data['investigationImage']),
      resolutionRemarks: _nullableString(data['resolutionRemarks']),
      resolutionImage: _nullableString(data['resolutionImage']),
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'studentName': studentName,
      'roomNumber': roomNumber,
      'hostelId': hostelId,
      'hostelName': hostelName,
      'title': title,
      'description': description,
      'category': category,
      'priority': priority,
      'imageUrl': imageUrl,
      'status': status,
      'assignedTo': assignedTo,
      'assignedToName': assignedToName,
      'investigationRemarks': investigationRemarks,
      'investigationImage': investigationImage,
      'resolutionRemarks': resolutionRemarks,
      'resolutionImage': resolutionImage,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }
}

/// Immutable audit entry stored in `complaint_history/{historyId}`.
class ComplaintHistoryModel {
  const ComplaintHistoryModel({
    required this.historyId,
    required this.complaintId,
    required this.changedBy,
    this.changedByName,
    this.changedByRole,
    required this.oldStatus,
    required this.newStatus,
    required this.remarks,
    this.timestamp,
  });

  final String historyId;
  final String complaintId;
  final String changedBy;
  final String? changedByName;
  final String? changedByRole;
  final String oldStatus;
  final String newStatus;
  final String remarks;
  final DateTime? timestamp;

  factory ComplaintHistoryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final rawTimestamp = data['timestamp'];
    DateTime? ts;
    if (rawTimestamp is Timestamp) {
      ts = rawTimestamp.toDate();
    } else if (rawTimestamp is DateTime) {
      ts = rawTimestamp;
    }

    return ComplaintHistoryModel(
      historyId: doc.id,
      complaintId: (data['complaintId'] as String? ?? '').trim(),
      changedBy: (data['changedBy'] as String? ?? '').trim(),
      changedByName: data['changedByName'] as String?,
      changedByRole: data['changedByRole'] as String?,
      oldStatus: (data['oldStatus'] as String? ?? '').trim(),
      newStatus: (data['newStatus'] as String? ?? '').trim(),
      remarks: (data['remarks'] as String? ?? '').trim(),
      timestamp: ts,
    );
  }
}
