import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart'; 
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../theme/app_theme.dart';

class AdminRevenueScreen extends StatefulWidget {
  const AdminRevenueScreen({super.key});

  @override
  State<AdminRevenueScreen> createState() => _AdminRevenueScreenState();
}

class _AdminRevenueScreenState extends State<AdminRevenueScreen> {
  List<dynamic> _chartData = [];
  List<dynamic> _transactions = [];
  bool _isLoading = true;
  double _maxRevenue = 100; 
  int _selectedDays = 7; 

  @override
  void initState() {
    super.initState();
    // Gọi hàm lấy toàn bộ dữ liệu ngay khi vào màn hình
    _fetchAllData();
  }

  Future<void> _fetchAllData() async {
    setState(() => _isLoading = true);
    // Chạy song song cả 2 API
    await Future.wait([
      _fetchRevenueChart(),
      _fetchTransactions()
    ]);
    if(mounted) setState(() => _isLoading = false);
  }

  Future<void> _fetchRevenueChart() async {
    final url = Uri.parse('http://127.0.0.1:8000/api/admin/revenue-chart?days=$_selectedDays');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        
        // Tìm max value để vẽ biểu đồ đẹp
        double maxVal = 0;
        for (var item in data) {
          if (item['value'] > maxVal) maxVal = (item['value'] as num).toDouble();
        }
        
        if(mounted) setState(() {
          _chartData = data;
          _maxRevenue = maxVal == 0 ? 100 : maxVal * 1.2;
        });
      }
    } catch (e) { print("Chart Error: $e"); }
  }

  Future<void> _fetchTransactions() async {
    final url = Uri.parse('http://127.0.0.1:8000/api/admin/revenue-transactions?days=$_selectedDays');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        if(mounted) setState(() {
          _transactions = json.decode(response.body);
        });
      }
    } catch (e) { print("Trans Error: $e"); }
  }

  @override
  Widget build(BuildContext context) {
    // Tính tổng doanh thu từ danh sách giao dịch đã tải
    double totalRevenue = _transactions
        .where((t) => ['confirmed', 'currently staying', 'completed'].contains(t['status']))
        .fold(0.0, (sum, item) => sum + (item['total_price'] as num));

    return Scaffold(
      appBar: AppBar(
        title: const Text("REVENUE ANALYTICS"), 
        backgroundColor: Colors.black87,
        actions: [
          // Dropdown chọn ngày
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              dropdownColor: Colors.black87,
              value: _selectedDays,
              icon: const Icon(Icons.calendar_today, color: Colors.white, size: 20),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              items: const [
                DropdownMenuItem(value: 7, child: Text("Last 7 Days")),
                DropdownMenuItem(value: 30, child: Text("Last 30 Days")),
                DropdownMenuItem(value: 90, child: Text("Last 3 Months")),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedDays = val);
                  _fetchAllData(); // Reload lại dữ liệu khi đổi ngày
                }
              },
            ),
          ),
          const SizedBox(width: 15),
        ],
      ),

      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thẻ tổng doanh thu
                Card(
                  color: Colors.green[50],
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 25,
                          backgroundColor: Colors.green,
                          child: Icon(Icons.attach_money, color: Colors.white, size: 30),
                        ),
                        const SizedBox(width: 20),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Total Revenue ($_selectedDays days)", style: TextStyle(color: Colors.grey[700])),
                            Text("\$${totalRevenue.toStringAsFixed(0)}", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.green)),
                          ],
                        )
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                Text("Revenue Chart", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                
                // --- CHART ---
                AspectRatio(
                  aspectRatio: 1.8,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 20, 10, 10),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10)]),
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: _maxRevenue,
                        gridData: FlGridData(show: false),
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                             tooltipBgColor: Colors.blueAccent,
                             getTooltipItem: (group, groupIndex, rod, rodIndex) {
                               return BarTooltipItem(
                                 '\$${rod.toY.toInt()}',
                                 const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                               );
                             },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                if (value.toInt() >= 0 && value.toInt() < _chartData.length) {
                                  String dateStr = _chartData[value.toInt()]['date'];
                                  // Hiển thị ngày ngắn gọn (MM-DD)
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(dateStr.substring(5), style: const TextStyle(fontSize: 10)),
                                  );
                                }
                                return const Text('');
                              },
                            ),
                          ),
                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: false),
                        barGroups: _chartData.asMap().entries.map((entry) {
                          return BarChartGroupData(
                            x: entry.key,
                            barRods: [
                              BarChartRodData(
                                toY: (entry.value['value'] as num).toDouble(),
                                color: AppTheme.accentColor,
                                width: 16,
                                borderRadius: BorderRadius.circular(4),
                              )
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 30),

                const Text("Recent Transactions", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                
                ListView.builder(
                  shrinkWrap: true, 
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _transactions.length,
                  itemBuilder: (context, index) {
                    final t = _transactions[index];
                    final isConfirmed = ['confirmed', 'currently staying', 'completed'].contains(t['status']);
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 1,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isConfirmed ? Colors.green[100] : Colors.grey[200],
                          child: Icon(Icons.receipt, color: isConfirmed ? Colors.green : Colors.grey),
                        ),
                        title: Text("#${t['booking_id']} - ${t['user']['full_name']}"),
                        subtitle: Text("${t['check_in_date']} | ${t['room']['room_name']}"),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              "+\$${t['total_price']}", 
                              style: TextStyle(fontWeight: FontWeight.bold, color: isConfirmed ? Colors.green : Colors.grey, fontSize: 16)
                            ),
                            Text(t['status'], style: const TextStyle(fontSize: 10, color: Colors.grey)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
    );
  }
}