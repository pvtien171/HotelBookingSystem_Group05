import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async'; // Để debounce search
import '../../theme/app_theme.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _allBookings = [];
  bool _isLoading = true;
  
  // Controller tìm kiếm
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce; 

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchBookings(); // Load lần đầu (tất cả)
  }

  // 1. GỌI API (CÓ SEARCH) 
  Future<void> _fetchBookings({String query = ""}) async {
    setState(() => _isLoading = true);
    
    String urlStr = 'http://127.0.0.1:8000/api/admin/bookings';
    if (query.isNotEmpty) {
      urlStr += '?search=$query';
    }

    try {
      final response = await http.get(Uri.parse(urlStr));
      if (response.statusCode == 200) {
        if(mounted) setState(() {
          _allBookings = json.decode(response.body);
          _isLoading = false;
        });
      }
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  // Xử lý khi gõ search (Debounce 500ms)
  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _fetchBookings(query: query);
    });
  }

  // 2. GỌI API ĐỔI TRẠNG THÁI 
  Future<void> _updateStatus(int bookingId, String newStatus) async {
    final url = Uri.parse('http://127.0.0.1:8000/api/admin/bookings/$bookingId/status');
    try {
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'status': newStatus})
      );
      if (response.statusCode == 200) {
        _fetchBookings(query: _searchCtrl.text); // Load lại (giữ nguyên kết quả tìm kiếm)
        if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Updated to $newStatus")));
      }
    } catch (e) { print(e); }
  }

  // 3. POPUP CHỌN TRẠNG THÁI 
  void _showStatusDialog(Map<String, dynamic> booking) {
    String currentStatus = booking['status'] ?? 'unknown';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Column(
          children: [
            const Text("Update Status", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Text("Booking #${booking['booking_id']}", style: const TextStyle(fontSize: 14, color: Colors.grey)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildStatusOption(ctx, booking['booking_id'], "Newly Booked", "newly booked", Icons.new_releases, Colors.orange, currentStatus == 'newly booked'),
              const SizedBox(height: 8),
              _buildStatusOption(ctx, booking['booking_id'], "Confirmed", "confirmed", Icons.check_circle, Colors.green, currentStatus == 'confirmed'),
              const SizedBox(height: 8),
              _buildStatusOption(ctx, booking['booking_id'], "Currently Staying", "currently staying", Icons.hotel, Colors.blue, currentStatus == 'currently staying'),
              const SizedBox(height: 8),
              _buildStatusOption(ctx, booking['booking_id'], "Completed", "completed", Icons.done_all, Colors.black54, currentStatus == 'completed'),
              const SizedBox(height: 8),
              _buildStatusOption(ctx, booking['booking_id'], "Cancelled", "cancelled", Icons.cancel, Colors.red, currentStatus == 'cancelled'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusOption(BuildContext ctx, int bookingId, String label, String value, IconData icon, Color color, bool isSelected) {
    return InkWell(
      onTap: () {
        if (!isSelected) {
          Navigator.pop(ctx);
          _updateStatus(bookingId, value);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.transparent,
          border: Border.all(color: isSelected ? color : Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 15),
            Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? color : Colors.black87, fontSize: 13)),
            const Spacer(),
            if (isSelected) Icon(Icons.check, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  // 4. HÀM LỌC DANH SÁCH THEO TAB
  List<dynamic> _filterBookings(String criteria) {
    if (criteria == 'all') return _allBookings;
    return _allBookings.where((b) => b['status'] == criteria).toList();
  }

  // 5. GIAO DIỆN LIST 
  Widget _buildBookingList(List<dynamic> bookings) {
    if (bookings.isEmpty) return const Center(child: Text("No bookings found.", style: TextStyle(color: Colors.grey)));
    
    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final item = bookings[index];
        final status = item['status'] ?? 'unknown';
        
        Color statusColor;
        switch (status) {
          case 'newly booked': statusColor = Colors.orange; break;
          case 'confirmed': statusColor = Colors.green; break;
          case 'currently staying': statusColor = Colors.blue; break;
          case 'completed': statusColor = Colors.grey; break;
          case 'cancelled': statusColor = Colors.red; break;
          default: statusColor = Colors.grey;
        }

        final roomName = item['room'] != null ? item['room']['room_name'] : "Unknown Room";
        final userName = item['user'] != null ? item['user']['full_name'] : "Unknown User";
        final userEmail = item['user'] != null ? item['user']['email'] : "";

        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _showStatusDialog(item), 
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("#${item['booking_id']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: statusColor.withOpacity(0.5))
                        ),
                        child: Text(status.toString().toUpperCase(), 
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor)
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 50, height: 50,
                        decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.hotel, color: statusColor),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(roomName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            // Hiển thị rõ tên và email khách
                            Text("Guest: $userName", style: TextStyle(fontSize: 13, color: Colors.grey[800], fontWeight: FontWeight.w500)),
                            Text("($userEmail)", style: TextStyle(fontSize: 12, color: Colors.grey[600], fontStyle: FontStyle.italic)),
                            const SizedBox(height: 4),
                            Text("${item['check_in_date']}  ➔  ${item['check_out_date']}", style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                        Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text("\$${item['total_price']}", 
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item['payment_method'] ?? "Cash", 
                            style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey)
                          ),
                        ],
                      )
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  Center(
                    child: Text(
                      "Tap to change status", 
                      style: TextStyle(color: Colors.grey[400], fontSize: 10, fontStyle: FontStyle.italic)
                    )
                  )
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("BOOKING MANAGER", style: TextStyle(fontSize: 16)), 
        backgroundColor: Colors.black87,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.accentColor,
          labelColor: AppTheme.accentColor, 
          unselectedLabelColor: Colors.white,
          isScrollable: true, 
          tabs: const [
            Tab(text: "ALL"),
            Tab(text: "NEW"),       
            Tab(text: "CONFIRMED"), 
            Tab(text: "STAYING"),   
          ],
        ),
      ),
      body: Column(
        children: [
          // THANH TÌM KIẾM
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 3))],
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: "Search guest name or email...",
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                suffixIcon: _searchCtrl.text.isNotEmpty 
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        _searchCtrl.clear();
                        _fetchBookings(); // Reset
                      },
                    ) 
                  : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 15),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: Colors.grey.shade300)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: Colors.grey.shade300)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: AppTheme.accentColor)),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
          ),

          // [BODY] TAB BAR VIEW
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildBookingList(_filterBookings('all')),
                    _buildBookingList(_filterBookings('newly booked')),
                    _buildBookingList(_filterBookings('confirmed')),
                    _buildBookingList(_filterBookings('currently staying')),
                  ],
                ),
          ),
        ],
      ),
    );
  }
}