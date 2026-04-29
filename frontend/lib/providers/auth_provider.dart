import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthProvider with ChangeNotifier {
  bool _isAuthenticated = false;
  String _role = 'guest'; 
  int? _userId;

  bool get isAuthenticated => _isAuthenticated;
  String get role => _role;
  int? get userId => _userId;

  // Hàm cập nhật dữ liệu thủ công
  void setAuthData(String role, int userId) {
    _role = role;
    _userId = userId;
    _isAuthenticated = true;
    notifyListeners(); 
  }


  Future<bool> login(String email, String password) async {
    // Đổi IP nếu cần: 10.0.2.2 cho Android Emulator, 127.0.0.1 cho Web/Windows
    final url = Uri.parse('http://127.0.0.1:8000/api/auth/login'); 
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'username_or_email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _isAuthenticated = true;
        _role = data['role']; 
        _userId = data['user_id'];
        notifyListeners();
        return true;
      }
    } catch (e) {
      print(e);
    }
    return false;
  }

  void logout() {
    _isAuthenticated = false;
    _role = 'guest';
    _userId = null;
    notifyListeners();
  }

  // Hàm Register với 4 tham số
  Future<bool> register(String name, String email, String phone, String password) async {
    final url = Uri.parse('http://127.0.0.1:8000/api/auth/register');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'full_name': name,
          'email': email,
          'phone': phone, 
          'password': password
        }),
      );
      if (response.statusCode == 200) {
        return true;
      }
    } catch (e) {
      print(e);
    }
    return false;
  }
} 