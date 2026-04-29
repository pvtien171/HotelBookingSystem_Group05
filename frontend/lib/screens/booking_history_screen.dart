import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  List<dynamic> _bookings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  // 1. Lấy danh sách đặt phòng
  Future<void> _fetchBookings() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    // Lưu ý: Đổi 127.0.0.1 nếu chạy Windows, 10.0.2.2 nếu chạy Android
    final url = Uri.parse('http://127.0.0.1:8000/api/bookings/user/${auth.userId}');
    
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            _bookings = json.decode(response.body);
            _isLoading = false;
          });
        }
      } else {
        // Xử lý khi server trả về lỗi
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 2. Xử lý Hủy phòng
  Future<void> _cancelBooking(int bookingId) async {
    // A. Hiện popup xác nhận
    bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Cancel Booking"),
        content: const Text("Are you sure you want to cancel this reservation?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("No")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true), 
            child: const Text("Yes, Cancel", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // B. Gọi API hủy
    final url = Uri.parse('http://127.0.0.1:8000/api/bookings/$bookingId/cancel');
    try {
      final response = await http.put(url);
      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Booking cancelled successfully")));
        _fetchBookings(); // Load lại danh sách ngay lập tức
      } else {
        // Hiển thị lỗi chi tiết từ backend 
        final errorData = json.decode(response.body);
        final errorMessage = errorData['detail'] ?? "Failed to cancel";
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage)));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error cancelling booking")));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_bookings.isEmpty) return const Center(child: Text("No bookings found."));

    return Scaffold(
      appBar: AppBar(title: const Text("MY BOOKINGS"), automaticallyImplyLeading: false),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _bookings.length,
        itemBuilder: (context, index) {
          final item = _bookings[index];
          final room = item['room'];
          final rawStatus = item['status'];
          final statusString = rawStatus != null ? rawStatus.toString() : "unknown";
          final isCancelled = statusString == 'cancelled';
          // Logic: Chỉ hiện nút Cancel nếu trạng thái là 'newly booked'
          final canCancel = statusString == 'newly booked';

          final paymentMethod = item['payment_method'] ?? "Pay at Hotel"; 

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // HÀNG 1: Ảnh + Thông tin chính + Giá
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Ảnh phòng
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                           "https://picsum.photos/200?random=${item['room_id']}", 
                           width: 80, height: 80, fit: BoxFit.cover,
                           errorBuilder: (context, error, stackTrace) => Container(width: 80, height: 80, color: Colors.grey),
                        ),
                      ),
                      const SizedBox(width: 16),
                      
                      // Thông tin chi tiết
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              room != null ? room['room_name'] : "Room #${item['room_id']}", 
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                            ),
                            const SizedBox(height: 5),
                            
                            // Badge Trạng thái
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isCancelled ? Colors.red[50] : Colors.green[50],
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(color: isCancelled ? Colors.red : Colors.green, width: 0.5)
                              ),
                              child: Text(
                                statusString.toUpperCase(), 
                                style: TextStyle(
                                  color: isCancelled ? Colors.red : Colors.green, 
                                  fontWeight: FontWeight.bold, fontSize: 11
                                )
                              ),
                            ),
                            const SizedBox(height: 5),
                            
                            // Hiển thị Phương thức thanh toán
                            Row(
                              children: [
                                Icon(
                                  paymentMethod == "Credit Card" ? Icons.credit_card : Icons.money,
                                  size: 14, color: Colors.grey
                                ),
                                const SizedBox(width: 4),
                                Text(paymentMethod, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            )
                          ],
                        ),
                      ),
                      
                      // Giá tiền
                      Text(
                        "\$${item['total_price']}", 
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.accentColor)
                      ),
                    ],
                  ),
                  
                  const Divider(height: 20),
                  
                  // Ngày tháng + Nút Cancel
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Ngày Check-in -> Check-out
                      Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                          const SizedBox(width: 5),
                          Text("${item['check_in_date']}  ➔  ${item['check_out_date']}", style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                        ],
                      ),
                      
                      // NÚT CANCEL (Chỉ hiện khi trạng thái là 'newly booked')
                      if (canCancel)
                        TextButton.icon(
                          onPressed: () => _cancelBooking(item['booking_id']),
                          icon: const Icon(Icons.cancel_outlined, size: 16, color: Colors.red),
                          label: const Text("Cancel", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            minimumSize: const Size(0, 30),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            backgroundColor: Colors.red[50]
                          ),
                        )
                    ],
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}