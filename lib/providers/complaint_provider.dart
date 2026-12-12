import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../core/constants/app_constants.dart';
import '../models/complaint_model.dart';
import '../models/hostel_model.dart';
import '../models/user_model.dart';
import '../services/cloudinary_service.dart';
import '../services/complaint_service.dart';
import '../services/firestore_service.dart';

/// Holds reactive complaint & hostel streams and executes role-scoped mutations.
class ComplaintProvider extends ChangeNotifier {
  ComplaintProvider({
    ComplaintService? complaintService,
    FirestoreService? firestoreService,
    CloudinaryService? cloudinaryService,
  })  : _complaintServiceOverride = complaintService,
        _firestoreServiceOverride = firestoreService,
        _cloudinaryService = cloudinaryService ?? CloudinaryService();

  final ComplaintService? _complaintServiceOverride;
  final FirestoreService? _firestoreServiceOverride;
  final CloudinaryService _cloudinaryService;

  ComplaintService? _complaintService;
  FirestoreService? _firestoreService;

  ComplaintService get _resolvedComplaintService =>
      _complaintService ??= (_complaintServiceOverride ?? ComplaintService());

  FirestoreService get _resolvedFirestoreService =>
      _firestoreService ??= (_firestoreServiceOverride ?? FirestoreService());

  StreamSubscription<List<ComplaintModel>>? _complaintsSub;
  StreamSubscription<List<HostelModel>>? _hostelsSub;
  StreamSubscription<int>? _studentsCountSub;

  String? _boundUid;
  List<ComplaintModel> _complaints = [];
  List<HostelModel> _hostels = [];
  int _totalStudentsCount = 0;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  List<ComplaintModel> get complaints => _complaints;
  List<HostelModel> get hostels => _hostels;
  int get totalStudentsCount => _totalStudentsCount;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  // Aggregate counters over the active role-scoped complaint list
  int get totalCount => _complaints.length;
  int get submittedCount =>
      _complaints.where((c) => c.status == AppConstants.statusSubmitted).length;
  int get underReviewCount => _complaints
      .where((c) => c.status == AppConstants.statusUnderReview)
      .length;
  int get verifiedCount =>
      _complaints.where((c) => c.status == AppConstants.statusVerified).length;
  int get pendingCount => _complaints.where((c) => c.isPending).length;
  int get inProgressCount =>
      _complaints.where((c) => c.status == AppConstants.statusInProgress).length;
  int get resolvedCount =>
      _complaints.where((c) => c.status == AppConstants.statusResolved).length;
  int get reopenedCount =>
      _complaints.where((c) => c.status == AppConstants.statusReopened).length;
  int get closedCount =>
      _complaints.where((c) => c.status == AppConstants.statusClosed).length;

  /// Subscribes to Firestore streams appropriate for the logged-in user's role.
  void bindForUser(UserModel? user) {
    if (user == null) {
      _clearSubscriptions();
      _boundUid = null;
      _complaints = [];
      _hostels = [];
      _totalStudentsCount = 0;
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    if (_boundUid == user.uid) return;
    if (Firebase.apps.isEmpty && _complaintServiceOverride == null) return;

    _clearSubscriptions();
    _boundUid = user.uid;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final Stream<List<ComplaintModel>> complaintStream;
    switch (user.role) {
      case AppConstants.roleStudent:
        complaintStream =
            _resolvedComplaintService.streamStudentComplaints(user.uid);
        break;
      case AppConstants.roleWarden:
        complaintStream = _resolvedComplaintService
            .streamHostelComplaints(user.hostelId ?? '');
        break;
      case AppConstants.roleAssistantWarden:
        complaintStream =
            _resolvedComplaintService.streamAssignedComplaints(user.uid);
        break;
      case AppConstants.roleChiefWarden:
        complaintStream = _resolvedComplaintService.streamAllComplaints();
        _hostelsSub =
            _resolvedFirestoreService.streamHostels().listen((hostels) {
          _hostels = hostels;
          notifyListeners();
        }, onError: (Object error) {
          _errorMessage = 'Failed to load hostels: $error';
          notifyListeners();
        });
        _studentsCountSub = _resolvedFirestoreService
            .streamTotalStudentsCount()
            .listen((count) {
          _totalStudentsCount = count;
          notifyListeners();
        }, onError: (_) {});
        break;
      default:
        complaintStream = const Stream.empty();
    }

    _complaintsSub = complaintStream.listen(
      (items) {
        _complaints = items;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = 'Could not load complaints: $error';
        notifyListeners();
      },
    );
  }

  Stream<ComplaintModel?> watchComplaint(String complaintId) {
    return _resolvedComplaintService.streamComplaintById(complaintId);
  }

  Stream<List<ComplaintHistoryModel>> watchComplaintHistory(
    String complaintId,
  ) {
    return _resolvedComplaintService.streamComplaintHistory(complaintId);
  }

  Future<UserModel?> findAssistantWardenForHostel(String hostelId) {
    return _resolvedFirestoreService.getAssistantWardenForHostel(hostelId);
  }

  Future<UserModel?> findUserById(String uid) {
    return _resolvedFirestoreService.getUserById(uid);
  }

  Future<int> getHostelStudentCount(String hostelId) {
    return _resolvedFirestoreService.getHostelStudentCount(hostelId);
  }

  /// Submits a student complaint and uploads any attached photo to Cloudinary.
  Future<String?> submitComplaint({
    required UserModel student,
    required String hostelName,
    required String title,
    required String description,
    required String category,
    required String priority,
    XFile? imageFile,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      String? imageUrl;
      if (imageFile != null) {
        imageUrl = await _cloudinaryService.uploadImage(
          imageFile,
          subfolder: 'reported',
        );
      }

      final id = await _resolvedComplaintService.createComplaint(
        student: student,
        hostelName: hostelName,
        title: title,
        description: description,
        category: category,
        priority: priority,
        imageUrl: imageUrl,
      );

      _isSubmitting = false;
      notifyListeners();
      return id;
    } catch (e) {
      _errorMessage = e.toString();
      _isSubmitting = false;
      notifyListeners();
      return null;
    }
  }

  /// Updates complaint status, assignment, priority, and resolution (Warden only).
  Future<bool> updateByWarden({
    required ComplaintModel complaint,
    required UserModel warden,
    required String newStatus,
    required String newPriority,
    String? assignedTo,
    String? assignedToName,
    String? investigationRemarks,
    String? resolutionRemarks,
    XFile? resolutionImageFile,
    required String historyRemarks,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      String? uploadedResolutionImage;
      if (resolutionImageFile != null) {
        uploadedResolutionImage = await _cloudinaryService.uploadImage(
          resolutionImageFile,
          subfolder: 'resolutions',
        );
      }

      await _resolvedComplaintService.updateComplaintByWarden(
        complaint: complaint,
        warden: warden,
        newStatus: newStatus,
        newPriority: newPriority,
        assignedTo: assignedTo,
        assignedToName: assignedToName,
        investigationRemarks: investigationRemarks,
        resolutionRemarks: resolutionRemarks,
        resolutionImage: uploadedResolutionImage,
        historyRemarks: historyRemarks,
      );

      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  /// Updates physical investigation findings (Assistant Warden only).
  Future<bool> updateInvestigation({
    required ComplaintModel complaint,
    required UserModel assistantWarden,
    required String newStatus,
    required String investigationRemarks,
    XFile? investigationImageFile,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      String? uploadedInvestigationImage;
      if (investigationImageFile != null) {
        uploadedInvestigationImage = await _cloudinaryService.uploadImage(
          investigationImageFile,
          subfolder: 'investigations',
        );
      }

      await _resolvedComplaintService.updateInvestigationByAssistantWarden(
        complaint: complaint,
        assistantWarden: assistantWarden,
        newStatus: newStatus,
        investigationRemarks: investigationRemarks,
        investigationImage: uploadedInvestigationImage,
      );

      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  /// Closes a resolved complaint (Student only).
  Future<bool> closeComplaint({
    required ComplaintModel complaint,
    required UserModel student,
    String? feedbackRemarks,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _resolvedComplaintService.closeComplaintByStudent(
        complaint: complaint,
        student: student,
        feedbackRemarks: feedbackRemarks,
      );
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  /// Reopens a resolved complaint (Student only).
  Future<bool> reopenComplaint({
    required ComplaintModel complaint,
    required UserModel student,
    required String reason,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _resolvedComplaintService.reopenComplaintByStudent(
        complaint: complaint,
        student: student,
        reason: reason,
      );
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  void _clearSubscriptions() {
    _complaintsSub?.cancel();
    _hostelsSub?.cancel();
    _studentsCountSub?.cancel();
    _complaintsSub = null;
    _hostelsSub = null;
    _studentsCountSub = null;
  }

  @override
  void dispose() {
    _clearSubscriptions();
    super.dispose();
  }
}
