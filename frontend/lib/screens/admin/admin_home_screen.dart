import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'admin_users_screen.dart';
import 'admin_rooms_screen.dart';
import 'admin_revenue_screen.dart';
import 'admin_bookings_screen.dart';
import '../home_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  Map<String, dynamic> _stats = {};
  List<dynamic> _bookings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAdminData();
  }

  Future<void> _fetchAdminData() async {
    // 1. Lấy Stats
    final urlStats = Uri.parse('http://127.0.0.1:8000/api/admin/stats');
    // 2. Lấy Bookings
    final urlBookings = Uri.parse('http://127.0.0.1:8000/api/admin/bookings');

    try {
      final resStats = await http.get(urlStats);
      final resBookings = await http.get(urlBookings);

      if (resStats.statusCode == 200 && resBookings.statusCode == 200) {
        if(mounted) {
          setState(() {
            _stats = json.decode(resStats.body);
            _bookings = json.decode(resBookings.body);
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print(e);
      if(mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateBookingStatus(int id, String status, String payStatus) async {
    final url = Uri.parse('http://127.0.0.1:8000/api/admin/bookings/$id');
    try {
      await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'status': status, 'payment_status': payStatus})
      );
      _fetchAdminData(); // Load lại dữ liệu
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Updated Successfully!")));
    } catch (e) {
      print(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("ADMIN DASHBOARD"), 
        backgroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
               Provider.of<AuthProvider>(context, listen: false).logout();
               Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => HomeScreen()),
                (route) => false
               );
            },
          )
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _fetchAdminData,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. PHẦN THỐNG KÊ (GRID VIEW)
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.5,
                    children: [
                      _buildStatCard("Revenue", "\$${_stats['revenue']}", Icons.attach_money, Colors.green, () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminRevenueScreen()));
                      }),
                      _buildStatCard("Bookings", "${_stats['total_bookings']}", Icons.book_online, Colors.blue, () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminBookingsScreen()))
                          .then((_) => _fetchAdminData());
                      }),
                      _buildStatCard("Users", "${_stats['total_users']}", Icons.people, Colors.orange, () {
                        Navigator.push(
                          context, 
                          MaterialPageRoute(builder: (_) => const AdminUsersScreen())).then((_) => _fetchAdminData());
                      }),
                      _buildStatCard("Rooms", "${_stats['total_rooms']}", Icons.bedroom_parent, Colors.purple, () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminRoomsScreen()))
                        .then((_) => _fetchAdminData());
                      }),
                    ],
                  ),
                  
                  const SizedBox(height: 25),
                  const Text("Recent Bookings", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),

                  // 2. DANH SÁCH BOOKING
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _bookings.length,
                    itemBuilder: (context, index) {
                      final item = _bookings[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.accentColor,
                            child: Text("#${item['booking_id']}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                          title: Text(item['user']['full_name'] ?? "Unknown User", style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text("${item['room']['room_name']} • \$${item['total_price']}"),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: item['status'] == 'confirmed' ? Colors.green[100] : Colors.red[100],
                              borderRadius: BorderRadius.circular(5)
                            ),
                            child: Text(item['status'].toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Check-in: ${item['check_in_date']}  |  Check-out: ${item['check_out_date']}"),
                                  Text("Payment: ${item['payment_method']} (${item['payment_status']})"),
                                  if(item['special_request'] != "") Text("Note: ${item['special_request']}", style: const TextStyle(fontStyle: FontStyle.italic)),
                                  const SizedBox(height: 15),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      // Nút Cancel
                                      if(item['status'] != 'cancelled')
                                      OutlinedButton(
                                        onPressed: () => _updateBookingStatus(item['booking_id'], 'cancelled', 'Refunded'),
                                        child: const Text("CANCEL", style: TextStyle(color: Colors.red)),
                                      ),
                                      const SizedBox(width: 10),
                                      // Nút Confirm & Paid
                                      if(item['status'] == 'confirmed' && item['payment_status'] == 'Pending')
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                        onPressed: () => _updateBookingStatus(item['booking_id'], 'confirmed', 'Paid'),
                                        child: const Text("MARK PAID", style: TextStyle(color: Colors.white)),
                                      )
                                    ],
                                  )
                                ],
                              ),
                            )
                          ],
                        ),
                      );
                    },
                  )
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.15), blurRadius: 6, spreadRadius: 2, offset: const Offset(0, 3),)],
        border: Border(left: BorderSide(color: color, width: 5))
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Center(
              child: Icon(
                icon,
                color: color,
                size: 60
              ),
            ),
          ),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    )
    );
  }
}