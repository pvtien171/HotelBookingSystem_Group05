import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../theme/app_theme.dart';

class AdminRoomFormScreen extends StatefulWidget {
  final Map<String, dynamic>? roomData; // Nếu null => Thêm mới, có data => Edit
  const AdminRoomFormScreen({super.key, this.roomData});

  @override
  State<AdminRoomFormScreen> createState() => _AdminRoomFormScreenState();
}

class _AdminRoomFormScreenState extends State<AdminRoomFormScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _imgCtrl = TextEditingController();
  final _sizeCtrl = TextEditingController(text: "30"); 
  
  bool _isEditing = false;
  bool _isSubmitting = false;

  // 1. Danh sách loại phòng (Phải khớp ID trong Database)
  final List<Map<String, dynamic>> _roomTypes = [
    {'id': 1, 'name': 'Standard'},
    {'id': 2, 'name': 'Deluxe'},
    {'id': 3, 'name': 'Suite'},
    {'id': 4, 'name': 'Penthouse'},
  ];
  
  // 2. Biến lưu loại phòng đang chọn 
  int _selectedTypeId = 1;

  // Danh sách Amenities
  final List<Map<String, dynamic>> _allAmenities = [
    {'id': 1, 'name': 'Wifi', 'icon': Icons.wifi},
    {'id': 2, 'name': 'AC', 'icon': Icons.ac_unit},
    {'id': 3, 'name': 'TV', 'icon': Icons.tv},
    {'id': 4, 'name': 'Pool', 'icon': Icons.pool},
    {'id': 5, 'name': 'Breakfast', 'icon': Icons.restaurant},
    {'id': 6, 'name': 'Parking', 'icon': Icons.local_parking},
    {'id': 7, 'name': 'Gym', 'icon': Icons.fitness_center},
  ];
  List<int> _selectedAmenityIds = [];

  @override
  void initState() {
    super.initState();
    if (widget.roomData != null) {
      _isEditing = true;
      _initData();
    }
  }

  void _initData() {
    final data = widget.roomData!;
    _nameCtrl.text = data['room_name'] ?? "";
    _priceCtrl.text = data['price_per_night']?.toString() ?? "0";
    _sizeCtrl.text = data['room_size']?.toString() ?? "30";
    
    // Xử lý Description
    String desc = data['description'] ?? "";
    if (desc.isEmpty && data['room_type'] != null) {
      desc = data['room_type']['description'] ?? "";
    }
    _descCtrl.text = desc;

    // Xử lý Image
    String img = "";
    if (data['images'] != null && (data['images'] as List).isNotEmpty) {
      img = data['images'][0]['image_url'];
    } else {
      img = data['image_url'] ?? "";
    }
    _imgCtrl.text = img;

    // Xử lý Room Type (Lấy ID cũ để hiển thị)
    if (data['room_type_id'] != null) {
      _selectedTypeId = data['room_type_id'];
    } else if (data['room_type'] != null) {
      _selectedTypeId = data['room_type']['room_type_id'] ?? 1;
    }

    // Xử lý Amenities
    if (data['amenities'] != null) {
      for (var am in data['amenities']) {
        if (am['amenity_id'] != null) {
          _selectedAmenityIds.add(am['amenity_id']); 
        }
      }
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final body = {
      "room_name": _nameCtrl.text,
      "room_type_id": _selectedTypeId, // Gửi ID loại phòng đã chọn
      "price_per_night": double.tryParse(_priceCtrl.text) ?? 0,
      "description": _descCtrl.text,
      "room_size": double.tryParse(_sizeCtrl.text) ?? 30.0,
      "min_capacity": 1,
      "max_capacity": 4, 
      "image_url": _imgCtrl.text,
      "status": "available",
      "amenity_ids": _selectedAmenityIds 
    };

    try {
      const String baseUrl = "http://127.0.0.1:8000"; 
      http.Response response;

      if (_isEditing) {
        final url = Uri.parse('$baseUrl/api/admin/rooms/${widget.roomData!['room_id']}');
        response = await http.put(url, headers: {'Content-Type': 'application/json'}, body: json.encode(body));
      } else {
        final url = Uri.parse('$baseUrl/api/admin/rooms');
        response = await http.post(url, headers: {'Content-Type': 'application/json'}, body: json.encode(body));
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Saved successfully!")));
        Navigator.pop(context, true); 
      } else {
         if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: ${response.body}")));
      }
    } catch (e) {
      print(e);
    } finally {
       if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? "Edit Room" : "Add New Room"), backgroundColor: Colors.black87),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Room Name
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: "Room Name", border: OutlineInputBorder()),
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),
              const SizedBox(height: 15),

              // 2. Room Type Dropdown
              DropdownButtonFormField<int>(
                value: _selectedTypeId,
                decoration: const InputDecoration(labelText: "Room Type", border: OutlineInputBorder()),
                items: _roomTypes.map((type) {
                  return DropdownMenuItem<int>(
                    value: type['id'],
                    child: Text(type['name']),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedTypeId = val!;
                  });
                },
              ),
              const SizedBox(height: 15),
              
              // 3. Price & Size
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "Price (\$)", border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? "Required" : null,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: TextFormField(
                      controller: _sizeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "Size (m²)", border: OutlineInputBorder()),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 15),
              TextFormField(
                controller: _imgCtrl,
                decoration: const InputDecoration(labelText: "Image URL (http...)", border: OutlineInputBorder()),
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: "Description", border: OutlineInputBorder()),
              ),
              
              const SizedBox(height: 25),
              const Divider(),
              
              // 4. Amenities
              const Text("Select Amenities", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: _allAmenities.map((amenity) {
                  final isSelected = _selectedAmenityIds.contains(amenity['id']);
                  return FilterChip(
                    label: Text(amenity['name']),
                    selected: isSelected,
                    onSelected: (bool selected) {
                      setState(() {
                        if (selected) {
                          _selectedAmenityIds.add(amenity['id']);
                        } else {
                          _selectedAmenityIds.remove(amenity['id']);
                        }
                      });
                    },
                    selectedColor: AppTheme.accentColor,
                    checkmarkColor: Colors.white,
                    labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87),
                  );
                }).toList(),
              ),

              const SizedBox(height: 40),
              
              // 5. Submit Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentColor),
                  onPressed: _isSubmitting ? null : _submitForm,
                  child: _isSubmitting 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(_isEditing ? "UPDATE ROOM" : "CREATE ROOM", style: const TextStyle(color: Colors.white)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}