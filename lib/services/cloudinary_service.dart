import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../core/constants/app_constants.dart';

/// Exception thrown when Cloudinary validation or upload fails.
class CloudinaryUploadException implements Exception {
  const CloudinaryUploadException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Handles unsigned image uploads to Cloudinary free tier.
/// Never stores or sends the Cloudinary API secret.
class CloudinaryService {
  CloudinaryService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  bool get isConfigured =>
      AppConstants.cloudinaryCloudName.isNotEmpty &&
      AppConstants.cloudinaryCloudName != 'YOUR_CLOUD_NAME' &&
      AppConstants.cloudinaryUploadPreset.isNotEmpty;

  /// Uploads an [XFile] image to Cloudinary using an unsigned upload preset
  /// and returns the secure HTTPS URL.
  Future<String> uploadImage(
    XFile imageFile, {
    String subfolder = 'complaints',
  }) async {
    if (!isConfigured) {
      throw const CloudinaryUploadException(
        'Cloudinary is not configured. Set CLOUDINARY_CLOUD_NAME and '
        'CLOUDINARY_UPLOAD_PRESET via --dart-define or in app_constants.dart.',
      );
    }

    // Validate extension
    final fileName = imageFile.name.toLowerCase();
    final ext = fileName.contains('.') ? fileName.split('.').last : '';
    if (ext.isNotEmpty && !AppConstants.allowedImageExtensions.contains(ext)) {
      throw const CloudinaryUploadException(
        'Unsupported image format. Please use JPG, PNG, or WEBP.',
      );
    }

    // Validate size
    final bytes = await imageFile.readAsBytes();
    if (bytes.length > AppConstants.maxImageBytes) {
      throw const CloudinaryUploadException(
        'Image exceeds 5 MB limit. Please choose a smaller photo.',
      );
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConstants.cloudinaryCloudName}/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConstants.cloudinaryUploadPreset
      ..fields['folder'] = '${AppConstants.cloudinaryUploadFolder}/$subfolder'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: imageFile.name.isNotEmpty ? imageFile.name : 'upload.jpg',
        ),
      );

    try {
      final streamedResponse = await _httpClient.send(request);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        String errorDetail = 'HTTP ${response.statusCode}';
        try {
          final parsed = jsonDecode(response.body) as Map<String, dynamic>;
          final err = parsed['error'] as Map<String, dynamic>?;
          if (err != null && err['message'] != null) {
            errorDetail = err['message'].toString();
          }
        } catch (_) {}
        throw CloudinaryUploadException(
          'Image upload failed: $errorDetail',
        );
      }

      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final secureUrl = payload['secure_url'] as String?;
      if (secureUrl == null || secureUrl.isEmpty) {
        throw const CloudinaryUploadException(
          'Cloudinary did not return a secure image URL.',
        );
      }
      return secureUrl;
    } on SocketException {
      throw const CloudinaryUploadException(
        'No internet connection. Unable to upload image to Cloudinary.',
      );
    } on CloudinaryUploadException {
      rethrow;
    } catch (e) {
      throw CloudinaryUploadException('Image upload error: $e');
    }
  }
}
