import 'package:dio/dio.dart';

class CloudinaryUploadResult {
  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
  });

  final String secureUrl;
  final String publicId;
}

class CloudinaryService {
  CloudinaryService({
    Dio? dio,
    String? cloudName,
    String? uploadPreset,
  }) : _dio = dio ?? Dio(),
       _cloudName =
           cloudName ??
           const String.fromEnvironment(
             'CLOUDINARY_CLOUD_NAME',
             defaultValue: 'dsywbdz3g',
           ),
       _uploadPreset =
           uploadPreset ??
           const String.fromEnvironment(
             'CLOUDINARY_UPLOAD_PRESET',
             defaultValue: 'Swapistry',
           );

  final Dio _dio;
  final String _cloudName;
  final String _uploadPreset;

  Future<CloudinaryUploadResult> uploadProfileImage({
    required String filePath,
    required String userId,
  }) {
    return _uploadImage(
      filePath: filePath,
      folder: 'swapistry/profiles/$userId',
      errorContext: 'profile image',
    );
  }

  Future<CloudinaryUploadResult> uploadChatImage({
    required String filePath,
    required String conversationId,
  }) {
    return _uploadImage(
      filePath: filePath,
      folder: 'swapistry/chats/$conversationId',
      errorContext: 'chat image',
    );
  }

  Future<CloudinaryUploadResult> _uploadImage({
    required String filePath,
    required String folder,
    required String errorContext,
  }) async {
    if (_cloudName.trim().isEmpty || _uploadPreset.trim().isEmpty) {
      throw Exception(
        'Cloudinary configuration is missing. Set CLOUDINARY_CLOUD_NAME and CLOUDINARY_UPLOAD_PRESET.',
      );
    }

    final uploadUrl =
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload';

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath),
      'upload_preset': _uploadPreset,
      'folder': folder,
    });

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        uploadUrl,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      final data = response.data;
      final secureUrl = data?['secure_url'] as String?;
      final publicId = data?['public_id'] as String?;

      if (secureUrl == null ||
          secureUrl.isEmpty ||
          publicId == null ||
          publicId.isEmpty) {
        throw Exception('Unexpected response from Cloudinary.');
      }

      return CloudinaryUploadResult(
        secureUrl: secureUrl,
        publicId: publicId,
      );
    } on DioException catch (e) {
      final serverMessage = e.response?.data is Map<String, dynamic>
          ? (e.response!.data['error']?['message'] as String?)
          : null;
      throw Exception(
        serverMessage ?? 'Failed to upload $errorContext to Cloudinary.',
      );
    }
  }
}
