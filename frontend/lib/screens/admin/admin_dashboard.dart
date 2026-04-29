import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'admin_rooms_screen.dart';
import 'admin_users_screen.dart';
import 'admin_bookings_screen.dart';
import 'admin_revenue_screen.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: Colors.black87,
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        children: [
          _buildAdminCard(context, "Room Management", Icons.hotel, Colors.blue, const AdminRoomsScreen()),
          _buildAdminCard(context, "User Management", Icons.people, Colors.green, const AdminUsersScreen()),
          _buildAdminCard(context, "Booking Management", Icons.book_online, Colors.orange, const AdminBookingsScreen()),
          _buildAdminCard(context, "Payment & Revenue", Icons.payment, Colors.red, const AdminRevenueScreen()),
        ],
      ),
    );
  }

  Widget _buildAdminCard(BuildContext context, String title, IconData icon, Color color, Widget page) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
            // Admin navigate to management pages
            Navigator.push(context, MaterialPageRoute(builder: (_) => page));
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: color),
            ),
            const SizedBox(height: 15),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}