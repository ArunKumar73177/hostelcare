import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../models/complaint_model.dart';
import '../models/user_model.dart';

/// Handles Firestore queries and atomic status-transition writes for complaints.
class ComplaintService {
  ComplaintService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _complaintsRef =>
      _firestore.collection(AppConstants.complaintsCollection);

  CollectionReference<Map<String, dynamic>> get _historyRef =>
      _firestore.collection(AppConstants.complaintHistoryCollection);

  /// Streams complaints filed by a specific student.
  Stream<List<ComplaintModel>> streamStudentComplaints(String studentId) {
    return _complaintsRef
        .where('studentId', isEqualTo: studentId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(ComplaintModel.fromFirestore).toList(),
        );
  }

  /// Streams all complaints belonging to a specific hostel.
  Stream<List<ComplaintModel>> streamHostelComplaints(String hostelId) {
    return _complaintsRef
        .where('hostelId', isEqualTo: hostelId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(ComplaintModel.fromFirestore).toList(),
        );
  }

  /// Streams complaints assigned to a specific Assistant Warden.
  Stream<List<ComplaintModel>> streamAssignedComplaints(
    String assistantWardenId,
  ) {
    return _complaintsRef
        .where('assignedTo', isEqualTo: assistantWardenId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(ComplaintModel.fromFirestore).toList(),
        );
  }

  /// Streams institution-wide complaints (for Chief Warden monitoring).
  Stream<List<ComplaintModel>> streamAllComplaints() {
    return _complaintsRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(ComplaintModel.fromFirestore).toList(),
        );
  }

  /// Streams a single complaint in real time.
  Stream<ComplaintModel?> streamComplaintById(String complaintId) {
    return _complaintsRef.doc(complaintId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return ComplaintModel.fromFirestore(doc);
    });
  }

  /// Streams immutable status history entries for a complaint.
  Stream<List<ComplaintHistoryModel>> streamComplaintHistory(
    String complaintId,
  ) {
    return _historyRef
        .where('complaintId', isEqualTo: complaintId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(ComplaintHistoryModel.fromFirestore).toList(),
        );
  }

  /// Creates a new complaint and records its initial history entry atomically.
  Future<String> createComplaint({
    required UserModel student,
    required String hostelName,
    required String title,
    required String description,
    required String category,
    required String priority,
    String? imageUrl,
  }) async {
    if (student.role != AppConstants.roleStudent) {
      throw StateError('Only students can submit complaints.');
    }
    if (student.hostelId == null || student.hostelId!.isEmpty) {
      throw StateError('No hostel assigned to this student profile.');
    }

    final complaintDoc = _complaintsRef.doc();
    final historyDoc = _historyRef.doc();
    final batch = _firestore.batch();

    batch.set(complaintDoc, {
      'studentId': student.uid,
      'studentName': student.name,
      'roomNumber': student.roomNumber,
      'hostelId': student.hostelId,
      'hostelName': hostelName,
      'title': title.trim(),
      'description': description.trim(),
      'category': category,
      'priority': priority,
      'imageUrl': imageUrl,
      'status': AppConstants.statusSubmitted,
      'assignedTo': null,
      'assignedToName': null,
      'investigationRemarks': null,
      'investigationImage': null,
      'resolutionRemarks': null,
      'resolutionImage': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.set(historyDoc, {
      'complaintId': complaintDoc.id,
      'changedBy': student.uid,
      'changedByName': student.name,
      'changedByRole': student.role,
      'oldStatus': 'New',
      'newStatus': AppConstants.statusSubmitted,
      'remarks': 'Complaint registered by ${student.name}.',
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    return complaintDoc.id;
  }

  /// Updates complaint review, assignment, investigation, or resolution by Warden.
  /// Enforces that Warden cannot set status to Closed.
  Future<void> updateComplaintByWarden({
    required ComplaintModel complaint,
    required UserModel warden,
    required String newStatus,
    required String newPriority,
    String? assignedTo,
    String? assignedToName,
    String? investigationRemarks,
    String? resolutionRemarks,
    String? resolutionImage,
    required String historyRemarks,
  }) async {
    if (warden.role != AppConstants.roleWarden) {
      throw StateError('Only a Warden can perform this action.');
    }
    if (warden.hostelId != complaint.hostelId) {
      throw StateError('Cannot modify complaints outside your assigned hostel.');
    }
    if (newStatus == AppConstants.statusClosed) {
      throw StateError(
        'Only the student can perform the final complaint closure.',
      );
    }
    if (complaint.status == AppConstants.statusClosed) {
      throw StateError('Closed complaints cannot be modified.');
    }

    final batch = _firestore.batch();
    final complaintDoc = _complaintsRef.doc(complaint.complaintId);
    final historyDoc = _historyRef.doc();

    final updateData = <String, dynamic>{
      'status': newStatus,
      'priority': newPriority,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (assignedTo != null) {
      updateData['assignedTo'] = assignedTo.isEmpty ? null : assignedTo;
      updateData['assignedToName'] =
          (assignedToName != null && assignedToName.isNotEmpty)
              ? assignedToName
              : null;
    }
    if (investigationRemarks != null) {
      updateData['investigationRemarks'] = investigationRemarks.trim();
    }
    if (resolutionRemarks != null) {
      updateData['resolutionRemarks'] = resolutionRemarks.trim();
    }
    if (resolutionImage != null && resolutionImage.isNotEmpty) {
      updateData['resolutionImage'] = resolutionImage;
    }

    batch.update(complaintDoc, updateData);

    batch.set(historyDoc, {
      'complaintId': complaint.complaintId,
      'changedBy': warden.uid,
      'changedByName': warden.name,
      'changedByRole': warden.role,
      'oldStatus': complaint.status,
      'newStatus': newStatus,
      'remarks': historyRemarks.trim().isNotEmpty
          ? historyRemarks.trim()
          : 'Updated by Warden (${warden.name}).',
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Updates physical investigation findings and progress by Assistant Warden.
  /// Assistant Warden cannot mark complaints Resolved or Closed.
  Future<void> updateInvestigationByAssistantWarden({
    required ComplaintModel complaint,
    required UserModel assistantWarden,
    required String newStatus,
    required String investigationRemarks,
    String? investigationImage,
  }) async {
    if (assistantWarden.role != AppConstants.roleAssistantWarden) {
      throw StateError('Only an Assistant Warden can perform this action.');
    }
    if (assistantWarden.hostelId != complaint.hostelId) {
      throw StateError('Cannot access complaints outside your assigned hostel.');
    }
    if (complaint.assignedTo != assistantWarden.uid) {
      throw StateError('This complaint is not assigned to you.');
    }
    if (newStatus != AppConstants.statusUnderReview &&
        newStatus != AppConstants.statusInProgress) {
      throw StateError(
        'Assistant Warden can only update status to Under Review or In Progress.',
      );
    }
    if (complaint.status == AppConstants.statusClosed) {
      throw StateError('Closed complaints cannot be modified.');
    }

    final batch = _firestore.batch();
    final complaintDoc = _complaintsRef.doc(complaint.complaintId);
    final historyDoc = _historyRef.doc();

    final updateData = <String, dynamic>{
      'status': newStatus,
      'investigationRemarks': investigationRemarks.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (investigationImage != null && investigationImage.isNotEmpty) {
      updateData['investigationImage'] = investigationImage;
    }

    batch.update(complaintDoc, updateData);

    batch.set(historyDoc, {
      'complaintId': complaint.complaintId,
      'changedBy': assistantWarden.uid,
      'changedByName': assistantWarden.name,
      'changedByRole': assistantWarden.role,
      'oldStatus': complaint.status,
      'newStatus': newStatus,
      'remarks': investigationRemarks.trim().isNotEmpty
          ? 'Investigation report: ${investigationRemarks.trim()}'
          : 'Investigation updated by Assistant Warden (${assistantWarden.name}).',
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Allows the owning student to close a resolved complaint.
  Future<void> closeComplaintByStudent({
    required ComplaintModel complaint,
    required UserModel student,
    String? feedbackRemarks,
  }) async {
    if (student.role != AppConstants.roleStudent ||
        student.uid != complaint.studentId) {
      throw StateError('Only the complaint owner can close this complaint.');
    }
    if (complaint.status != AppConstants.statusResolved) {
      throw StateError(
        'A complaint can only be closed once it is marked Resolved.',
      );
    }

    final batch = _firestore.batch();
    batch.update(_complaintsRef.doc(complaint.complaintId), {
      'status': AppConstants.statusClosed,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final note = (feedbackRemarks != null && feedbackRemarks.trim().isNotEmpty)
        ? feedbackRemarks.trim()
        : 'Complaint verified and closed by student.';

    batch.set(_historyRef.doc(), {
      'complaintId': complaint.complaintId,
      'changedBy': student.uid,
      'changedByName': student.name,
      'changedByRole': student.role,
      'oldStatus': complaint.status,
      'newStatus': AppConstants.statusClosed,
      'remarks': note,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Allows the owning student to reopen a resolved complaint if unsatisfied.
  Future<void> reopenComplaintByStudent({
    required ComplaintModel complaint,
    required UserModel student,
    required String reason,
  }) async {
    if (student.role != AppConstants.roleStudent ||
        student.uid != complaint.studentId) {
      throw StateError('Only the complaint owner can reopen this complaint.');
    }
    if (complaint.status != AppConstants.statusResolved) {
      throw StateError('Only a Resolved complaint can be reopened.');
    }
    if (reason.trim().isEmpty) {
      throw StateError('Please provide a reason for reopening the complaint.');
    }

    final batch = _firestore.batch();
    batch.update(_complaintsRef.doc(complaint.complaintId), {
      'status': AppConstants.statusReopened,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.set(_historyRef.doc(), {
      'complaintId': complaint.complaintId,
      'changedBy': student.uid,
      'changedByName': student.name,
      'changedByRole': student.role,
      'oldStatus': complaint.status,
      'newStatus': AppConstants.statusReopened,
      'remarks': 'Reopened by student: ${reason.trim()}',
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}
