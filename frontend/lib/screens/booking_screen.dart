import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart'; 
import '../models/room_data.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class BookingScreen extends StatefulWidget {
  final Room room;
  const BookingScreen({super.key, required this.room});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DateTime? _checkInDate;
  DateTime? _checkOutDate;
  int _guests = 1;
  final _specialRequestController = TextEditingController();
  bool _isSubmitting = false;
  String _selectedPaymentMethod = "Pay at Hotel";
  final List<String> _paymentMethods = ["Pay at Hotel", "Credit Card", "E-Wallet"];

  // Tính tổng tiền
  double get _totalPrice {
    if (_checkInDate == null || _checkOutDate == null) return 0;
    int nights = _checkOutDate!.difference(_checkInDate!).inDays;
    if (nights < 1) return 0;
    return nights * widget.room.price;
  }

  Future<void> _createBookingAPI() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    setState(() => _isSubmitting = true);

    // Đổi IP tùy môi trường (127.0.0.1 hoặc 10.0.2.2)
    final url = Uri.parse('http://127.0.0.1:8000/api/bookings/'); 
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'user_id': auth.userId,
          'room_id': widget.room.id,
          'check_in_date': DateFormat('yyyy-MM-dd').format(_checkInDate!),
          'check_out_date': DateFormat('yyyy-MM-dd').format(_checkOutDate!),
          'number_of_guests': _guests,
          'total_price': _totalPrice,
          'special_request': _specialRequestController.text,
          'payment_method': _selectedPaymentMethod, // Gửi phương thức thanh toán lên
        }),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        _showResultDialog(context, "Booking Confirmed", "Your reservation has been successfully created!", true);
      } else if (response.statusCode == 400) {
        final errorData = json.decode(response.body);
        _showResultDialog(context, "Booking Failed", errorData['detail'], false);
      } else {
        throw Exception("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      if (!mounted) return;
      _showResultDialog(context, "Error", e.toString().replaceAll("Exception: ", ""), false);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // XỬ LÝ KHI BẤM NÚT CONFIRM 
  void _onConfirmPressed() {
    // Validate trước
    if (_checkInDate == null || _checkOutDate == null) {
      _showResultDialog(context, "Missing Dates", "Please select check-in and check-out dates.", false);
      return;
    }

    // Điều hướng theo phương thức thanh toán
    if (_selectedPaymentMethod == "Pay at Hotel") {
      _createBookingAPI(); // Gọi luôn
    } else if (_selectedPaymentMethod == "Credit Card") {
      _showCreditCardPopup(); // Hiện popup nhập thẻ
    } else if (_selectedPaymentMethod == "E-Wallet") {
      _showQRCodePopup(); // Hiện QR Code
    }
  }

  // POPUP CREDIT CARD
  void _showCreditCardPopup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text("Enter Card Details"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(decoration: const InputDecoration(labelText: "Card Number", prefixIcon: Icon(Icons.credit_card), border: OutlineInputBorder())),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: TextField(decoration: const InputDecoration(labelText: "Expiry (MM/YY)", border: OutlineInputBorder()))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(decoration: const InputDecoration(labelText: "CVV", border: OutlineInputBorder()))),
                ],
              ),
              const SizedBox(height: 10),
              TextField(decoration: const InputDecoration(labelText: "Card Holder Name", border: OutlineInputBorder())),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentColor, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx); // Đóng popup
              _createBookingAPI(); // -> GỌI API
            }, 
            child: const Text("PAY NOW")
          ),
        ],
      ),
    );
  }

  // --- 4. POPUP QR CODE (E-WALLET) ---
  void _showQRCodePopup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Center(child: Text("Scan to Pay")),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 200, height: 200,
              decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(10)),
              // Dùng API tạo QR Code demo
              child: Image.network(
                "https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=https://www.youtube.com/watch?v=dQw4w9WgXcQ${widget.room.id}_Price_${_totalPrice}",
                fit: BoxFit.cover,
                loadingBuilder: (ctx, child, loading) {
                  if (loading == null) return child;
                  return const Center(child: CircularProgressIndicator());
                },
                errorBuilder: (ctx, err, stack) => const Icon(Icons.qr_code_2, size: 100),
              ),
            ),
            const SizedBox(height: 20),
            Text("Total: \$${_totalPrice.toStringAsFixed(0)}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.accentColor)),
            const SizedBox(height: 10),
            const Text("Please scan this QR code with your E-Wallet app.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx); // Đóng popup
              _createBookingAPI(); // -> GỌI API
            }, 
            child: const Text("I HAVE PAID")
          ),
        ],
      ),
    );
  }

  // Chọn ngày
  Future<void> _selectDate(BuildContext context, bool isCheckIn) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(primary: AppTheme.primaryColor, onPrimary: AppTheme.accentColor),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isCheckIn) {
          _checkInDate = picked;
          // Reset check-out nếu nó trước check-in
          if (_checkOutDate != null && _checkOutDate!.isBefore(picked)) {
            _checkOutDate = null;
          }
        } else {
          _checkOutDate = picked;
        }
      });
    }
  }

  Future<void> _submitBooking() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    
    // Validate trước khi gửi
    if (_checkInDate == null || _checkOutDate == null) {
      _showResultDialog(context, "Missing Dates", "Please select check-in and check-out dates.", false);
      return;
    }

    setState(() => _isSubmitting = true);

    // Lưu ý: Đổi IP 127.0.0.1 (Windows) hoặc 10.0.2.2 (Android Emulator)
    final url = Uri.parse('http://127.0.0.1:8000/api/bookings/'); 
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'user_id': auth.userId,
          'room_id': widget.room.id,
          'check_in_date': DateFormat('yyyy-MM-dd').format(_checkInDate!),
          'check_out_date': DateFormat('yyyy-MM-dd').format(_checkOutDate!),
          'number_of_guests': _guests,
          'total_price': _totalPrice,
          'special_request': _specialRequestController.text,
          'payment_method': _selectedPaymentMethod
        }),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        // Thành công: Hiện popup giữa màn hình
        _showResultDialog(context, "Booking Confirmed", "Your reservation has been successfully created!", true);
      } else if (response.statusCode == 400) {
        // Hết phòng: Hiện popup giữa màn hình
        final errorData = json.decode(response.body);
        _showResultDialog(context, "Booking Failed", errorData['detail'], false);
      } else {
        throw Exception("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      if (!mounted) return;
      // LỖI KẾT NỐI/KHÁC: Hiện popup giữa màn hình
      _showResultDialog(context, "Error", e.toString().replaceAll("Exception: ", ""), false);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  // Hàm hiển thị Popup giữa màn hình
  void _showResultDialog(BuildContext context, String title, String message, bool isSuccess) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Column(
          children: [
            Icon(
              isSuccess ? Icons.check_circle : Icons.error,
              color: isSuccess ? Colors.green : Colors.red,
              size: 60,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                color: isSuccess ? Colors.green : Colors.red,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx); // Đóng Dialog
              if (isSuccess) {
                Navigator.pop(context); // Nếu thành công thì thoát màn hình Booking
              }
            },
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Book ${widget.room.name}")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thông tin phòng tóm tắt
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(widget.room.imageUrl, width: 100, height: 80, fit: BoxFit.cover),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.room.type, style: const TextStyle(color: Colors.grey)),
                    Text("\$${widget.room.price} / night", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.accentColor)),
                  ],
                )
              ],
            ),
            const Divider(height: 30),

            // Chọn ngày
            const Text("Select Dates", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildDateSelector("Check-in", _checkInDate, () => _selectDate(context, true)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildDateSelector("Check-out", _checkOutDate, () => _selectDate(context, false)),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Số khách
            const Text("Guests", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Slider(
              value: _guests.toDouble(),
              min: 1,
              max: widget.room.capacity.toDouble(),
              divisions: widget.room.capacity - 1,
              label: "$_guests Guests",
              activeColor: AppTheme.accentColor,
              onChanged: (val) => setState(() => _guests = val.toInt()),
            ),
            Center(child: Text("$_guests Guests")),
            
            const SizedBox(height: 20),

            TextField(
              controller: _specialRequestController,
              decoration: const InputDecoration(
                labelText: "Special Requests (Optional)",
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),

            const SizedBox(height: 20),
            const Divider(),

            const Text("Payment Method", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),
             Column(
               children: _paymentMethods.map((method) {
                 return RadioListTile<String>(
                   title: Text(method, style: const TextStyle(fontWeight: FontWeight.bold)),
                   subtitle: Text(method == "Pay at Hotel" ? "Pay when you check-in" : "Instant payment"),
                   secondary: Icon(
                     method == "Credit Card" ? Icons.credit_card : 
                     method == "E-Wallet" ? Icons.account_balance_wallet : Icons.money,
                     color: AppTheme.accentColor,
                   ),
                   value: method,
                   groupValue: _selectedPaymentMethod,
                   activeColor: AppTheme.accentColor,
                   onChanged: (val) {
                     setState(() {
                       _selectedPaymentMethod = val!;
                     });
                   },
                 );
               }).toList(),
             ),
            
            const SizedBox(height: 20),

            // Tổng tiền & Button
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(10)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Total Price:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text("\$${_totalPrice.toStringAsFixed(0)}", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _onConfirmPressed,
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentColor),
                child: _isSubmitting 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text("CONFIRM BOOKING", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelector(String label, DateTime? date, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(
              date == null ? "--/--/----" : DateFormat('dd/MM/yyyy').format(date),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}