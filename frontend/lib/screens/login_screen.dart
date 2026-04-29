import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import 'register_screen.dart'; 
import 'forgot_password_screen.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  bool _isLoading = false;

  void _showBannedDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false, 
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Column(
          children: [
            const Icon(Icons.block, color: Colors.red, size: 60),
            const SizedBox(height: 10),
            const Text(
              "ACCOUNT BANNED", 
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)
            ),
          ],
        ),
        content: Text(
          message, 
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(ctx);
              },
              child: const Text("I UNDERSTAND"),
            ),
          )
        ],
      ),
    );
  }

  void _handleLogin() async {
    setState(() => _isLoading = true);
    final url = Uri.parse('http://127.0.0.1:8000/api/auth/login');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username_or_email': _emailController.text,
          'password': _passController.text,
        }),
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200) {
        // --- THÀNH CÔNG ---
        final role = data['role'];
        final userId = data['user_id'];
        if (!mounted) return;
        final auth = Provider.of<AuthProvider>(context, listen: false);
        auth.setAuthData(role, userId);

        if (auth.role == 'admin') {
        Navigator.pushNamedAndRemoveUntil(context, '/admin', (route) => false);
      } else {
        Navigator.pop(context); // Quay về Home để tiếp tục đặt phòng
      }
    } else if (response.statusCode == 403) {
      // --- BỊ BAN (Code 403) ---
      if (!mounted) return;
      _showBannedDialog(data['detail'] ?? "Your account has been banned.");
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Login Failed!")));
    }
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Connection Error: $e")));
  } finally {
    if (mounted) setState(() => _isLoading = false);
  }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryColor, 
      appBar: AppBar(title: const Text("LOGIN"), elevation: 0),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.hotel_class, size: 80, color: AppTheme.accentColor),
              const SizedBox(height: 20),
              const Text("Welcome Back", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 40),
              
              _buildTextField("Email / Username", _emailController, false),
              const SizedBox(height: 16),
              _buildTextField("Password", _passController, true),
              
              const SizedBox(height: 5),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                    context, 
                    MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
                    );
                  },
                  child: const Text("Forgot Password?", style: TextStyle(color: AppTheme.accentColor)),
                ),
              ),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("SIGN IN"),
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text("Don't have an account? Sign Up", style: TextStyle(color: AppTheme.accentColor)),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, bool isPass) {
    return TextField(
      controller: controller,
      obscureText: isPass,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey),
        enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: AppTheme.accentColor), borderRadius: BorderRadius.circular(8)),
        filled: true,
        fillColor: Colors.white10,
      ),
    );
  }
}