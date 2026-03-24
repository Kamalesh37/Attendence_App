import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../db/db_helper.dart';
import '../db/face_api_service.dart';
import 'user_dashboard.dart';
import 'admin_dashboard.dart';

class LoginSignupPage extends StatefulWidget {
  const LoginSignupPage({super.key});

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
  bool _loading = false;

  // Camera (user only)
  Future<void> _captureFromCamera() async {
    final XFile? img = await picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
    );
    if (img != null) setState(() => _faceImage = img);
  }

  // Gallery (signup only)
  Future<void> _pickFromGallery() async {
    final XFile? img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) setState(() => _faceImage = img);
  }

  Future<void> _submit() async {
    if (!_isAdmin && _faceImage == null) {
      _msg("Please capture or select your face");
      return;
    }

    setState(() => _loading = true);

    try {
      // 🔐 ADMIN LOGIN (NO SIGNUP)
      if (_isAdmin) {
        final admin = await db.getUser(
          _email.text.trim(),
          _password.text.trim(),
        );

        if (admin == null || admin['role'] != 'admin') {
          _msg("Invalid admin credentials");
          return;
        }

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
        final user = await db.getUser(
          _email.text.trim(),
          _password.text.trim(),
        );

        if (user == null) {
          _msg("Invalid credentials");
          return;
        }

        final ok = await faceApi.verifyFace(
          _email.text.trim(),
          _faceImage!,
        );

        if (!ok) {
          _msg("Face verification failed");
          return;
        }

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
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text.trim(),
        );

        final enrolled = await faceApi.enrollFace(
          _email.text.trim(),
          _faceImage!,
        );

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
      setState(() => _loading = false);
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
                  backgroundImage: _faceImage != null
                      ? Image.network(_faceImage!.path).image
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
