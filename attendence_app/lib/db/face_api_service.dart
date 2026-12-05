import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../config/api_config.dart';

class FaceApiService {
  static const String enrollUrl = "${ApiConfig.baseUrl}/api/face/enroll/";
  static const String verifyUrl = "${ApiConfig.baseUrl}/api/face/verify/";

  Future<Map<String, dynamic>> _postFace(
    String url,
    String email,
    XFile image,
  ) async {
    final request = http.MultipartRequest('POST', Uri.parse(url));
    request.fields['email'] = email;

    final bytes = await image.readAsBytes();
    request.files.add(
      http.MultipartFile.fromBytes(
        'face',
        bytes,
        filename: 'face.jpg',
      ),
    );

    final res = await request.send().timeout(ApiConfig.requestTimeout);
    final body = await res.stream.bytesToString();

    Map<String, dynamic>? data;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        data = decoded;
      }
    } catch (_) {}

    if (res.statusCode != 200 || data == null) {
      final msg = data?['message'] ?? data?['error'];
      throw Exception(
        msg != null ? msg.toString() : "Face API error (HTTP ${res.statusCode})",
      );
    }

    return data;
  }

  Future<bool> enrollFace(String email, XFile image) async {
    final data = await _postFace(enrollUrl, email, image);
    return data['success'] == true;
  }

  Future<bool> verifyFace(String email, XFile image) async {
    final data = await _postFace(verifyUrl, email, image);
    return data['match'] == true;
  }
}
