import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../db/db_helper.dart';
import '../db/face_api_service.dart';
import 'user_dashboard.dart';
import 'admin_dashboard.dart';

class LoginSignupPage extends StatefulWidget {
  final XFile? initialFaceImage;
  final Uint8List? initialFaceBytes;

  const LoginSignupPage({
    super.key,
    this.initialFaceImage,
    this.initialFaceBytes,
  });

  @override
  State<LoginSignupPage> createState() => _LoginSignupPageState();
}

class _LoginSignupPageState extends State<LoginSignupPage> {
  bool _isLogin = true;
  bool _isAdmin = false;

  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();

  final DBHelper db = DBHelper();
  final FaceApiService faceApi = FaceApiService();
  final ImagePicker picker = ImagePicker();

  XFile? _faceImage;
  Uint8List? _faceBytes;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _faceImage = widget.initialFaceImage;
    _faceBytes = widget.initialFaceBytes;
    if (_faceImage == null) {
      _recoverLostImage();
    }
  }

  Future<void> _recoverLostImage() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final response = await picker.retrieveLostData();
      if (response.isEmpty || response.file == null) return;
      final bytes = await response.file!.readAsBytes();
      if (!mounted) return;
      setState(() {
        _faceImage = response.file;
        _faceBytes = bytes;
      });
    } catch (_) {}
  }

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // Camera (user only)
  Future<void> _captureFromCamera() async {
    try {
      final XFile? img = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        // Skip Android's ImageResizer (which decodes full-res bitmaps with inSampleSize=1);
        // the Flask backend already downscales images to 640px in OpenCV.
        maxWidth: _isAndroid ? null : 640,
        maxHeight: _isAndroid ? null : 640,
        imageQuality: _isAndroid ? 100 : 80,
      );
      if (img != null) {
        final bytes = await img.readAsBytes();
        if (!mounted) return;
        setState(() {
          _faceImage = img;
          _faceBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) _msg("Camera error: $e");
    }
  }

  // Gallery (signup only)
  Future<void> _pickFromGallery() async {
    try {
      final XFile? img = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _isAndroid ? null : 640,
        maxHeight: _isAndroid ? null : 640,
        imageQuality: _isAndroid ? 100 : 80,
      );
      if (img != null) {
        final bytes = await img.readAsBytes();
        if (!mounted) return;
        setState(() {
          _faceImage = img;
          _faceBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) _msg("Gallery error: $e");
    }
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text.trim();
    final name = _name.text.trim();

    if (!_isAdmin && !_isLogin && name.isEmpty) {
      _msg("Please enter your name");
      return;
    }

    if (email.isEmpty || password.isEmpty) {
      _msg("Please enter email and password");
      return;
    }

    if (!_isAdmin && _faceImage == null) {
      _msg("Please capture or select your face");
      return;
    }

    setState(() => _loading = true);

    try {
      // 🔐 ADMIN LOGIN (NO SIGNUP)
      if (_isAdmin) {
        final admin = await db.getUser(email, password);

        if (admin == null || admin['role'] != 'admin') {
          _msg("Invalid admin credentials");
          return;
        }

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const AdminDashboard(),
          ),
        );
        return;
      }

      // 👤 USER LOGIN
      if (_isLogin) {
        final user = await db.getUser(email, password);

        if (user == null) {
          _msg("Invalid credentials");
          return;
        }

        final ok = await faceApi.verifyFace(email, _faceImage!);

        if (!ok) {
          _msg("Face verification failed");
          return;
        }

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => UserDashboard(
              userId: user['id'],
              email: user['email'],
            ),
          ),
        );
      }

      // 🆕 USER SIGNUP
      else {
        await db.insertUser(
          name: name,
          email: email,
          password: password,
        );

        final enrolled = await faceApi.enrollFace(email, _faceImage!);

        if (!enrolled) {
          _msg("Face enrollment failed");
          return;
        }

        _msg("Signup successful. Please login.");
        setState(() => _isLogin = true);
      }
    } catch (e) {
      _msg("Error: $e");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _msg(String s) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isAdmin
              ? "Admin Login"
              : _isLogin
                  ? "Face Login"
                  : "Face Signup",
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Face preview (users only)
              if (!_isAdmin)
                CircleAvatar(
                  radius: 50,
                  backgroundImage: _faceBytes != null
                      ? ResizeImage(MemoryImage(_faceBytes!), width: 240)
                      : null,
                ),

              const SizedBox(height: 12),

              // Camera button (users only)
              if (!_isAdmin)
                ElevatedButton.icon(
                  icon: const Icon(Icons.camera_alt),
                  label: const Text("Capture from Camera"),
                  onPressed: _captureFromCamera,
                ),

              // Gallery (signup only)
              if (!_isAdmin && !_isLogin)
                OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library),
                  label: const Text("Select from Gallery"),
                  onPressed: _pickFromGallery,
                ),

              if (!_isAdmin && !_isLogin)
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: "Name"),
                ),

              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: const InputDecoration(labelText: "Email"),
              ),

              TextField(
                controller: _password,
                decoration: const InputDecoration(labelText: "Password"),
                obscureText: true,
              ),

              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const CircularProgressIndicator()
                    : Text(
                        _isAdmin
                            ? "Login as Admin"
                            : _isLogin
                                ? "Login"
                                : "Signup",
                      ),
              ),

              // ❌ SIGNUP TOGGLE HIDDEN FOR ADMIN
              if (!_isAdmin)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isLogin = !_isLogin;
                      _faceImage = null;
                      _faceBytes = null;
                    });
                  },
                  child: Text(
                    _isLogin ? "Create account" : "Already have an account",
                  ),
                ),

              const Divider(height: 30),

              // Switch between Admin ↔ User
              TextButton.icon(
                icon: const Icon(Icons.admin_panel_settings),
                label: Text(
                  _isAdmin ? "Switch to User Login" : "Admin Login",
                ),
                onPressed: () {
                  setState(() {
                    _isAdmin = !_isAdmin;
                    _isLogin = true; // admin has no signup
                    _faceImage = null;
                    _faceBytes = null;
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
