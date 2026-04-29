import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import '../../theme/app_theme.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<dynamic> _users = [];
  bool _isLoading = true;
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  // API Get Users
  Future<void> _fetchUsers({String query = ""}) async {
    setState(() => _isLoading = true);
    String url = 'http://127.0.0.1:8000/api/admin/users';
    if (query.isNotEmpty) url += '?search=$query';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        if(mounted) setState(() {
          _users = json.decode(response.body);
          _isLoading = false;
        });
      }
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () => _fetchUsers(query: query));
  }

  // API Delete User
  Future<void> _deleteUser(int userId) async {
    try {
      final response = await http.delete(Uri.parse('http://127.0.0.1:8000/api/admin/users/$userId'));
      if (response.statusCode == 200) {
        _fetchUsers(query: _searchCtrl.text);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("User deleted")));
      } else {
        final err = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err['detail'] ?? "Error")));
      }
    } catch (e) { print(e); }
  }

  // Mở Dialog Thêm/Sửa
  void _showUserForm({Map<String, dynamic>? user}) {
    showDialog(
      context: context,
      builder: (_) => _UserFormDialog(
        userData: user,
        onSave: () => _fetchUsers(query: _searchCtrl.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("USER MANAGEMENT"), backgroundColor: Colors.black87),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.accentColor,
        child: const Icon(Icons.person_add, color: Colors.white),
        onPressed: () => _showUserForm(), 
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: "Search Name or Email...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 15),
              ),
            ),
          ),
          
          // User List
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : _users.isEmpty 
                ? const Center(child: Text("No users found"))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _users.length,
                    itemBuilder: (context, index) {
                      final u = _users[index];
                      final bool isAdmin = u['role'] == 'admin';
                      
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isAdmin ? Colors.red.withOpacity(0.1) : Colors.blue.withOpacity(0.1),
                            child: Icon(isAdmin ? Icons.admin_panel_settings : Icons.person, 
                              color: isAdmin ? Colors.red : Colors.blue),
                          ),
                          title: Text(u['full_name'] ?? "No Name", style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u['email'] ?? ""),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  // Thống kê Booking
                                  _buildStatChip(Icons.shopping_bag, "${u['booking_count']} Books"),
                                  const SizedBox(width: 8),
                                  // Thống kê Chi tiêu
                                  _buildStatChip(Icons.attach_money, "\$${u['total_spending']}"),
                                  const SizedBox(width: 8),
                                  // Status Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: u['status'] == 'active' ? Colors.green[50] : Colors.red[50],
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: u['status'] == 'active' ? Colors.green : Colors.red, width: 0.5)
                                    ),
                                    child: Text((u['status'] ?? "").toUpperCase(), 
                                      style: TextStyle(fontSize: 10, color: u['status'] == 'active' ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
                                  )
                                ],
                              )
                            ],
                          ),
                          trailing: PopupMenuButton(
                            onSelected: (value) {
                              if (value == 'edit') _showUserForm(user: u);
                              if (value == 'delete') _deleteUser(u['user_id']);
                            },
                            itemBuilder: (ctx) => [
                              const PopupMenuItem(value: 'edit', child: Text("Edit Info & Role")),
                              const PopupMenuItem(value: 'delete', child: Text("Delete User", style: TextStyle(color: Colors.red))),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 12, color: Colors.grey),
        const SizedBox(width: 2),
        Text(text, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}

// DIALOG FORM THÊM/SỬA USER 
class _UserFormDialog extends StatefulWidget {
  final Map<String, dynamic>? userData; // Nếu null => Add new
  final VoidCallback onSave;

  const _UserFormDialog({this.userData, required this.onSave});

  @override
  State<_UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<_UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController(); 
  
  String _role = "user";
  String _status = "active";
  bool _isEditing = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.userData != null) {
      _isEditing = true;
      _nameCtrl.text = widget.userData!['full_name'] ?? "";
      _emailCtrl.text = widget.userData!['email'] ?? "";
      _phoneCtrl.text = widget.userData!['phone'] ?? "";
      _role = widget.userData!['role'] ?? "user";
      _status = widget.userData!['status'] ?? "active";
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final body = {
      "full_name": _nameCtrl.text,
      "email": _emailCtrl.text,
      "phone": _phoneCtrl.text,
      "role": _role,
      "status": _status,
      // Nếu là edit mà không nhập pass thì thôi, nếu add new thì bắt buộc
      if (_passCtrl.text.isNotEmpty || !_isEditing) "password": _passCtrl.text,
    };

    try {
      final urlStr = _isEditing 
        ? 'http://127.0.0.1:8000/api/admin/users/${widget.userData!['user_id']}'
        : 'http://127.0.0.1:8000/api/admin/users';
      
      final method = _isEditing ? http.put : http.post;
      final response = await method(
        Uri.parse(urlStr),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        widget.onSave();
        if(mounted) Navigator.pop(context);
      } else {
         final err = json.decode(response.body);
         if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err['detail'] ?? "Error")));
      }
    } catch (e) {
      print(e);
    } finally {
      if(mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? "Edit User" : "Add New User"),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: "Full Name"),
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),
              TextFormField(
                controller: _emailCtrl,
                decoration: const InputDecoration(labelText: "Email"),
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),
              TextFormField(
                controller: _phoneCtrl,
                decoration: const InputDecoration(labelText: "Phone"),
              ),
              TextFormField(
                controller: _passCtrl,
                decoration: InputDecoration(
                  labelText: _isEditing ? "New Password (Optional)" : "Password",
                  hintText: _isEditing ? "Leave empty to keep current" : ""
                ),
                validator: (v) => (!_isEditing && v!.isEmpty) ? "Required" : null,
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                value: _role,
                decoration: const InputDecoration(labelText: "Role"),
                items: const [
                  DropdownMenuItem(value: "user", child: Text("User")),
                  DropdownMenuItem(value: "admin", child: Text("Admin")),
                ],
                onChanged: (v) => setState(() => _role = v!),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _status,
                decoration: const InputDecoration(labelText: "Status"),
                items: const [
                  DropdownMenuItem(value: "active", child: Text("Active")),
                  DropdownMenuItem(value: "inactive", child: Text("Inactive")),
                ],
                onChanged: (v) => setState(() => _status = v!),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(_isEditing ? "Update" : "Create"),
        )
      ],
    );
  }
}