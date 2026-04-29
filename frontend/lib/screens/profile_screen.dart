import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import 'contact_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _passController = TextEditingController();
  String _currentEmail = "";
  String? _selectedGender;
  final List<String> _genders = ["Male", "Female", "Other"];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final url = Uri.parse('http://127.0.0.1:8000/api/auth/profile/${auth.userId}');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _nameController.text = data['full_name'] ?? "";
          _phoneController.text = data['phone'] ?? "";
          _addressController.text = data['address'] ?? "";
          _currentEmail = data['email'] ?? "";
          _selectedGender = data['gender'];
          if (_selectedGender != null && !_genders.contains(_selectedGender)) {
            _selectedGender = null;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      print(e);
    }
  }

  Future<void> _updateProfile() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final url = Uri.parse('http://127.0.0.1:8000/api/auth/profile/${auth.userId}');
    
    Map<String, dynamic> body = {
      'full_name': _nameController.text,
      'phone': _phoneController.text,
      'address': _addressController.text,
      'gender': _selectedGender,
    };
    //test
    try {
      final response = await http.put(
        url, 
        headers: {'Content-Type': 'application/json'}, 
        body: json.encode(body)
      );
    
    if (response.statusCode == 200) {
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Updated successfully!")));
    }
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // void _showChangeEmailDialog() {
  //   final newEmailController = TextEditingController();
  //   final otpController = TextEditingController();
    
  //   bool isOtpSent = false;
  //   bool isSubmitting = false;
  //   String? errorMessage;

  //   showDialog(
  //     context: context,
  //     builder: (context) {
  //       return StatefulBuilder(
  //         builder: (context, setStateDialog) {
            
  //           // BƯỚC 1: Gửi yêu cầu lấy OTP
  //           Future<void> sendOtp() async {
  //             if (newEmailController.text.isEmpty || !newEmailController.text.contains('@')) {
  //                setStateDialog(() => errorMessage = "Invalid email format");
  //                return;
  //             }
  //             setStateDialog(() { isSubmitting = true; errorMessage = null; });

  //             final url = Uri.parse('http://127.0.0.1:8000/api/auth/request-change-email');
  //             try {
  //               final response = await http.post(
  //                 url,
  //                 headers: {'Content-Type': 'application/json'},
  //                 body: json.encode({'new_email': newEmailController.text}),
  //               );

  //               if (response.statusCode == 200) {
  //                 setStateDialog(() => isOtpSent = true); // Chuyển sang giao diện nhập OTP
  //               } else {
  //                 final data = json.decode(response.body);
  //                 setStateDialog(() => errorMessage = data['detail']);
  //               }
  //             } catch(e) {
  //               setStateDialog(() => errorMessage = "Connection error");
  //             } finally {
  //               setStateDialog(() => isSubmitting = false);
  //             }
  //           }

  //           // BƯỚC 2: Xác nhận OTP
  //           Future<void> verifyOtp() async {
  //             if (otpController.text.length < 6) {
  //                setStateDialog(() => errorMessage = "Invalid OTP");
  //                return;
  //             }
  //             setStateDialog(() { isSubmitting = true; errorMessage = null; });

  //             final auth = Provider.of<AuthProvider>(context, listen: false);
  //             final url = Uri.parse('http://127.0.0.1:8000/api/auth/verify-change-email/${auth.userId}');
              
  //             try {
  //               final response = await http.post(
  //                 url,
  //                 headers: {'Content-Type': 'application/json'},
  //                 body: json.encode({
  //                   'new_email': newEmailController.text,
  //                   'otp': otpController.text
  //                 }),
  //               );

  //               if (response.statusCode == 200) {
  //                 if(!mounted) return;
  //                 // Cập nhật UI bên ngoài
  //                 setState(() {
  //                   _currentEmail = newEmailController.text;
  //                 });
  //                 Navigator.pop(context);
  //                 ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Email updated successfully!")));
  //               } else {
  //                 final data = json.decode(response.body);
  //                 setStateDialog(() => errorMessage = data['detail']);
  //               }
  //             } catch(e) {
  //                setStateDialog(() => errorMessage = "Connection error");
  //             } finally {
  //                setStateDialog(() => isSubmitting = false);
  //             }
  //           }

  //           return AlertDialog(
  //             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
  //             title: const Text("Change Email", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
  //             content: Column(
  //               mainAxisSize: MainAxisSize.min,
  //               children: [
  //                 if (!isOtpSent) ...[
  //                   const Text("Enter your new email address. We will send an OTP code to verify it."),
  //                   const SizedBox(height: 15),
  //                   TextField(
  //                     controller: newEmailController,
  //                     decoration: InputDecoration(
  //                       labelText: "New Email",
  //                       prefixIcon: const Icon(Icons.email),
  //                       border: const OutlineInputBorder(),
  //                       errorText: errorMessage
  //                     ),
  //                   ),
  //                 ] else ...[
  //                   Text("OTP sent to ${newEmailController.text}"),
  //                   const SizedBox(height: 15),
  //                   TextField(
  //                     controller: otpController,
  //                     decoration: InputDecoration(
  //                       labelText: "Enter 6-digit OTP",
  //                       prefixIcon: const Icon(Icons.lock_clock),
  //                       border: const OutlineInputBorder(),
  //                       errorText: errorMessage
  //                     ),
  //                     keyboardType: TextInputType.number,
  //                   ),
  //                 ]
  //               ],
  //             ),
  //             actions: [
  //               TextButton(
  //                 onPressed: () => Navigator.pop(context),
  //                 child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
  //               ),
  //               ElevatedButton(
  //                 onPressed: isSubmitting ? null : (isOtpSent ? verifyOtp : sendOtp),
  //                 style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentColor),
  //                 child: isSubmitting 
  //                   ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
  //                   : Text(isOtpSent ? "Verify & Update" : "Send OTP", style: const TextStyle(color: Colors.white)),
  //               ),
  //             ],
  //           );
  //         }
  //       );
  //     }
  //   );
  // }

  void _showChangePasswordDialog() {
    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();
    
    String? currentPassError;
    String? confirmPassError;
    bool isSubmitting = false;
  
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {

        return StatefulBuilder(
          builder: (context, setStateDialog) {
            
            Future<void> handleChangePassword() async {
              // 1. Reset lỗi cũ
              setStateDialog(() {
                currentPassError = null;
                confirmPassError = null;
              });

              // 2. Validate Client: Confirm Password
              if (newPassController.text != confirmPassController.text) {
                setStateDialog(() => confirmPassError = "Passwords do not match");
                return;
              }
              if (newPassController.text.isEmpty) return;

              setStateDialog(() => isSubmitting = true);

              // 3. Gọi API
              final auth = Provider.of<AuthProvider>(context, listen: false);
              final url = Uri.parse('http://127.0.0.1:8000/api/auth/change-password/${auth.userId}');

              try {
                final response = await http.post(
                  url,
                  headers: {'Content-Type': 'application/json'},
                  body: json.encode({
                    'old_password': currentPassController.text,
                    'new_password': newPassController.text
                  }),
                );

                if (response.statusCode == 200) {
                  // Thành công
                  if (!mounted) return;
                  Navigator.pop(context); // Đóng Dialog
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Password changed successfully!")));
                } else if (response.statusCode == 400) {
                  // Lỗi từ Server (Sai pass cũ)
                  final data = json.decode(response.body);
                  setStateDialog(() => currentPassError = data['detail']); // Hiện lỗi đỏ ngay box Current Password
                }
              } catch (e) {
                print(e);
              } finally {
                setStateDialog(() => isSubmitting = false);
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              title: const Center(child: Text("Change Password", style: TextStyle(fontWeight: FontWeight.bold))),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Box 1: Current Password
                  TextField(
                    controller: currentPassController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "Current Password",
                      errorText: currentPassError,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  // Box 2: New Password
                  TextField(
                    controller: newPassController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: "New Password",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Box 3: Confirm Password
                  TextField(
                    controller: confirmPassController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "Confirm Password",
                      errorText: confirmPassError, 
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: isSubmitting ? null : handleChangePassword,
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentColor),
                  child: isSubmitting 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text("Update Password", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(title: const Text("MY PROFILE"), automaticallyImplyLeading: false),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
             const CircleAvatar(radius: 40, backgroundColor: AppTheme.accentColor, child: Icon(Icons.person, size: 40, color: Colors.white)),

             const SizedBox(height: 20),

             _buildField("Full Name", _nameController),

             const SizedBox(height: 10),
             
             Row(
               children: [
                 Expanded(
                   child: TextField(
                     controller: TextEditingController(text: _currentEmail),
                     readOnly: true,
                     decoration: const InputDecoration(
                       labelText: "Email (Verified)", 
                       border: OutlineInputBorder(),
                       filled: true, fillColor: Colors.black12,
                       prefixIcon: Icon(Icons.email_outlined)
                     ),
                   ),
                 ),
                //  const SizedBox(width: 10),
                //  IconButton(
                //    onPressed: _showChangeEmailDialog, 
                //    icon: const Icon(Icons.edit_square, color: AppTheme.accentColor),
                //    tooltip: "Change Email",
                //  )
               ],
             ),
             
             const SizedBox(height: 15),

             DropdownButtonFormField<String>(
               value: _selectedGender,
               decoration: const InputDecoration(
                 labelText: "Gender (Optional)",
                 border: OutlineInputBorder(),
                 contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
               ),
               items: _genders.map((gender) => DropdownMenuItem(value: gender, child: Text(gender))).toList(),
               onChanged: (val) => setState(() => _selectedGender = val),
             ),
              const SizedBox(height: 10),

             _buildField("Phone", _phoneController),

             const SizedBox(height: 10),

             _buildField("Address", _addressController),

             const SizedBox(height: 30),

             TextButton.icon(
              onPressed: _showChangePasswordDialog, // Gọi Popup
              icon: const Icon(Icons.lock_reset, size: 18, color: Colors.grey),
              label: const Text(
                "Change Password",
                style: TextStyle(
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.bold
                )
               ),
             ),

             const SizedBox(height: 20),

             SizedBox(
               width: double.infinity,
               height: 50,
               child: ElevatedButton(
                onPressed: _updateProfile, 
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentColor, foregroundColor: Colors.white), 
                child: const Text("SAVE CHANGES", style: TextStyle(fontWeight: FontWeight.bold)),
             ),
         ),
               
              const SizedBox(height: 30),

          ],
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, {bool isPass = false}) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label, 
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      ),
    );
  }
}