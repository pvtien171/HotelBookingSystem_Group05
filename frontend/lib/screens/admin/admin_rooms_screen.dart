import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'admin_room_form_screen.dart'; 
import '../../theme/app_theme.dart';

class AdminRoomsScreen extends StatefulWidget {
  const AdminRoomsScreen({super.key});

  @override
  State<AdminRoomsScreen> createState() => _AdminRoomsScreenState();
}

class _AdminRoomsScreenState extends State<AdminRoomsScreen> {
  List<dynamic> _rooms = [];
  bool _isLoading = true;

  // Map amenities by Name instead of ID to be safer
  final Map<String, IconData> _amenityIcons = {
    'Wifi': Icons.wifi,
    'AC': Icons.ac_unit,
    'TV': Icons.tv,
    'Pool': Icons.pool,
    'Breakfast': Icons.restaurant,
    'Parking': Icons.local_parking,
    'Gym': Icons.fitness_center,
  };

  @override
  void initState() {
    super.initState();
    _fetchRooms();
  }

  Future<void> _fetchRooms() async {
    final url = Uri.parse('http://127.0.0.1:8000/api/rooms/');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        if(mounted) setState(() {
          _rooms = json.decode(response.body);
          _isLoading = false;
        });
      }
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteRoom(int roomId) async {
    final url = Uri.parse('http://127.0.0.1:8000/api/admin/rooms/$roomId');
    try {
      final response = await http.delete(url);
      if (response.statusCode == 200) {
        _fetchRooms();
        if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Room deleted!")));
      }
    } catch (e) { print(e); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("ROOM MANAGEMENT"), backgroundColor: Colors.black87),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.accentColor,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () async {
          final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminRoomFormScreen()));
          if (result == true) _fetchRooms(); 
        },
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _rooms.length,
            itemBuilder: (context, index) {
              final room = _rooms[index];
              
              // 1. HANDLE IMAGES (Array vs String)
              String displayImage = "https://via.placeholder.com/300x150";
              if (room['images'] != null && (room['images'] as List).isNotEmpty) {
                displayImage = room['images'][0]['image_url'];
              } else if (room['image_url'] != null) {
                displayImage = room['image_url'];
              }

              // 2. HANDLE DATA & FALLBACKS
              final amenities = room['amenities'] as List<dynamic>? ?? [];
              final String status = room['status'] ?? 'available'; 
              final bool isAvailable = status == 'available';
              
              // Description: Check root, if null check inside room_type
              final String description = room['description'] 
                  ?? (room['room_type'] != null ? room['room_type']['description'] : "No description available");

              return Card(
                elevation: 4,
                margin: const EdgeInsets.only(bottom: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // COVER IMAGE 
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                          child: Image.network(
                            displayImage,
                            width: double.infinity, height: 160, fit: BoxFit.cover,
                            errorBuilder: (ctx, _, __) => Container(height: 160, color: Colors.grey[300], child: const Icon(Icons.image_not_supported)),
                          ),
                        ),
                        Positioned(
                          top: 10, right: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: isAvailable ? Colors.green : Colors.red,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                            ),
                          ),
                        )
                      ],
                    ),

                    // CONTENT 
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(room['room_name'] ?? "No Name", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                              ),
                              Text("\$${room['price_per_night']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.primaryColor)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          
                          // Display Description
                          Text(
                            description, 
                            maxLines: 2, 
                            overflow: TextOverflow.ellipsis, 
                            style: TextStyle(color: Colors.grey[600], fontSize: 13)
                          ),
                          const SizedBox(height: 10),
                          
                          // Stats
                          Row(
                            children: [
                              _buildInfoChip(Icons.square_foot, "${room['room_size'] ?? 0} m²"),
                              const SizedBox(width: 10),
                              _buildInfoChip(Icons.people, "${room['min_capacity'] ?? 1}-${room['max_capacity'] ?? 4} Guests"),
                            ],
                          ),

                          const SizedBox(height: 12),
                          const Divider(),
                          
                          // Amenities
                          if (amenities.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              children: amenities.map((am) {
                                // Map icon by name
                                final iconData = _amenityIcons[am['amenity_name']] ?? Icons.check_circle_outline;
                                return Tooltip(
                                  message: am['amenity_name'] ?? "",
                                  child: Icon(iconData, size: 20, color: Colors.grey[700]),
                                );
                              }).toList(),
                            )
                          else 
                            const Text("No amenities info", style: TextStyle(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic)),

                          const SizedBox(height: 12),
                          
                          // Buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(Icons.edit, size: 16),
                                label: const Text("Edit"),
                                onPressed: () async {
                                   final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => AdminRoomFormScreen(roomData: room)));
                                   if (result == true) _fetchRooms();
                                },
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.delete, size: 16),
                                label: const Text("Delete"),
                                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                                onPressed: () => _deleteRoom(room['room_id']),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(4)),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }
}