import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/room_data.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import 'booking_screen.dart';

class RoomDetailScreen extends StatefulWidget {
  final Room room;

  const RoomDetailScreen({super.key, required this.room});

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  late Room _currentRoom;
  bool _isLoading = true;

  // Map icon để hiển thị đúng hình theo tên từ DB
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
    _currentRoom = widget.room;
    _fetchRoomDetail();
  }

  Future<void> _fetchRoomDetail() async {
    final url = Uri.parse('http://127.0.0.1:8000/api/rooms/${widget.room.id}');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _currentRoom = Room.fromJson(data);
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print("Error fetching detail: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // 1. HEADER ẢNH
          SliverAppBar(
            expandedHeight: 300.0,
            pinned: true,
            backgroundColor: AppTheme.primaryColor,
            leading: IconButton(
              icon: const CircleAvatar(
                backgroundColor: Colors.white70,
                child: Icon(Icons.arrow_back, color: Colors.black),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    _currentRoom.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey[300],
                      child: const Center(child: Icon(Icons.image_not_supported, size: 50, color: Colors.grey)),
                    ),
                  ),
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter, end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. NỘI DUNG CHI TIẾT
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tên phòng & Rating
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Room #${_currentRoom.id}", style: TextStyle(color: Colors.grey[500], fontSize: 14)),
                            const SizedBox(height: 4),
                            Text(
                              _currentRoom.name,
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.accentColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.star, color: AppTheme.accentColor, size: 18),
                            SizedBox(width: 4),
                            Text("5.0", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentColor)),
                          ],
                        ),
                      )
                    ],
                  ),
                  
                  const SizedBox(height: 15),

                  // Stats (Views & Bookings)
                  Row(
                    children: [
                      _buildStatBadge(Icons.visibility, "${_currentRoom.views} Views"),
                      const SizedBox(width: 15),
                      _buildStatBadge(Icons.bookmark_added, "${_currentRoom.bookings} Bookings"),
                    ],
                  ),

                  const SizedBox(height: 20),
                  
                  // Thông số cơ bản
                  Row(
                    children: [
                      _buildInfoTag(Icons.king_bed, _currentRoom.type),
                      const SizedBox(width: 10),
                      _buildInfoTag(Icons.person, "${_currentRoom.capacity} Guests"),
                      const SizedBox(width: 10),
                      _buildInfoTag(Icons.aspect_ratio, "${_currentRoom.size} m²"),
                    ],
                  ),

                  const SizedBox(height: 25),
                  const Divider(),
                  const SizedBox(height: 15),

                  // Mô tả
                  const Text("Description", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(
                    _currentRoom.description.isNotEmpty 
                      ? _currentRoom.description 
                      : "Experience luxury and comfort in our ${_currentRoom.name}.",
                    style: TextStyle(color: Colors.grey[600], height: 1.5, fontSize: 15),
                  ),

                  const SizedBox(height: 25),

                  const Text("Amenities", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  
                  if (_currentRoom.amenities.isNotEmpty)
                    Wrap(
                      spacing: 20, runSpacing: 15,
                      children: _currentRoom.amenities.map((name) {
                        // Lấy icon từ Map, nếu không có thì dùng icon mặc định
                        final icon = _amenityIcons[name] ?? Icons.check_circle_outline;
                        return _buildAmenityIcon(icon, name);
                      }).toList(),
                    )
                  else
                    const Text("No amenities listed for this room.", style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
                  
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),

      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("\$${_currentRoom.price.toStringAsFixed(0)}", 
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.accentColor)),
                    const Text("/ night", style: TextStyle(color: Colors.grey, fontSize: 13)),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: ElevatedButton(
                  onPressed: () {
                    if (authProvider.isAuthenticated) {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => BookingScreen(room: _currentRoom)));
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please login to book a room")));
                      Navigator.pushNamed(context, '/login');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 5,
                  ),
                  child: const Text("Book Now", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBadge(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.accentColor),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: Colors.grey[800], fontSize: 14, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildInfoTag(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(color: Colors.grey[800], fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildAmenityIcon(IconData icon, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.05), borderRadius: BorderRadius.circular(15)),
          child: Icon(icon, color: AppTheme.primaryColor, size: 24),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}