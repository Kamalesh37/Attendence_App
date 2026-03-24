import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class FaceApiService {
  static const String enrollUrl = "http://192.168.29.133:5000/api/face/enroll/";
  static const String verifyUrl = "http://192.168.29.133:5000/api/face/verify/";

  Future<bool> enrollFace(String email, XFile image) async {
    final request = http.MultipartRequest('POST', Uri.parse(enrollUrl));
    request.fields['email'] = email;

    final bytes = await image.readAsBytes();
    request.files.add(
      http.MultipartFile.fromBytes(
        'face',
        bytes,
        filename: 'face.jpg',
      ),
    );

    final res = await request.send();
    final body = await res.stream.bytesToString();
    final data = jsonDecode(body);


    return data['success'] == true;
  }

  Future<bool> verifyFace(String email, XFile image) async {
    final request = http.MultipartRequest('POST', Uri.parse(verifyUrl));
    request.fields['email'] = email;

    final bytes = await image.readAsBytes();
    request.files.add(
      http.MultipartFile.fromBytes(
        'face',
        bytes,
        filename: 'face.jpg',
      ),
    );

    final res = await request.send();
    final body = await res.stream.bytesToString();
    final data = jsonDecode(body);

    return data['match'] == true;
  }
}
