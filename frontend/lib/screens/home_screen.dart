import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../models/room_data.dart';
import 'booking_screen.dart';
import 'booking_history_screen.dart';
import 'profile_screen.dart';
import 'contact_screen.dart';
import 'room_detail_screen.dart'; 

// WIDGET CHÍNH (CHỨA NAVIGATION BAR)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const RoomListTab(),      // Tab 0: Search Rooms
    const BookingHistoryScreen(), // Tab 1: History
    const ContactScreen(),  // Tab 2: Contact
    const ProfileScreen(),    // Tab 3: Profile
  ];

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: AppTheme.accentColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if ((index == 1 || index == 3) && !authProvider.isAuthenticated) {
            Navigator.pushNamed(context, '/login');
          } else {
            setState(() => _currentIndex = index);
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.search), label: "Search"),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: "My Bookings"),
          BottomNavigationBarItem(icon: Icon(Icons.support_agent), label: "Contact"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}

// WIDGET CON: DANH SÁCH PHÒNG (GỌI API)
class RoomListTab extends StatefulWidget {
  const RoomListTab({super.key});

  @override
  State<RoomListTab> createState() => _RoomListTabState();
}

class _RoomListTabState extends State<RoomListTab> {
  String _searchQuery = "";
  String _selectedType = "All";
  RangeValues _priceRange = const RangeValues(0, 1000);

  // Biến trạng thái cho Sắp xếp
  String _sortOption = "None"; // "Price", "Capacity", "None"
  bool _sortAscending = true;

  // Biến trạng thái cho Lọc Ngày
  DateTimeRange? _selectedDateRange;

  List<Room> _allRoomsFromApi = [];
  List<Room> _displayedRooms = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRooms();
  }

  // FETCH ROOMS VỚI QUERY DATE
  Future<void> _fetchRooms() async {
    setState(() => _isLoading = true);
    
    String baseUrl = 'http://127.0.0.1:8000/api/rooms/';
    
    if (_selectedDateRange != null) {
      String checkIn = _selectedDateRange!.start.toIso8601String().split('T')[0];
      String checkOut = _selectedDateRange!.end.toIso8601String().split('T')[0];
      baseUrl += '?check_in=$checkIn&check_out=$checkOut';
    }

    final url = Uri.parse(baseUrl);

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final rooms = data.map((json) => Room.fromJson(json)).toList();

        if (mounted) {
          setState(() {
            _allRoomsFromApi = rooms;
            // Sau khi fetch mới, ta reset list hiển thị và chạy lại bộ lọc client (giá, tên)
            _displayedRooms = rooms;
            _isLoading = false;
          });
          _filterRooms();
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error fetching rooms: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // LOGIC LỌC & SẮP XẾP
  void _filterRooms() {
    setState(() {
      // 1. Lọc dữ liệu
      var filtered = _allRoomsFromApi.where((room) {
        // Tìm kiếm
        final query = _searchQuery.toLowerCase();
        final matchSearch = room.name.toLowerCase().contains(query) ||
            room.type.toLowerCase().contains(query);

        // Loại phòng
        final matchType = _selectedType == "All" || room.type.toLowerCase() == _selectedType.toLowerCase();

        // Giá
        final matchPrice = room.price >= _priceRange.start && room.price <= _priceRange.end;

        return matchSearch && matchType && matchPrice;
      }).toList();

      // 2. Sắp xếp dữ liệu
      if (_sortOption == "Price") {
        filtered.sort((a, b) => _sortAscending
            ? a.price.compareTo(b.price) 
            : b.price.compareTo(a.price)); 
      } else if (_sortOption == "Capacity") {
        filtered.sort((a, b) => _sortAscending
            ? a.capacity.compareTo(b.capacity) 
            : b.capacity.compareTo(a.capacity)); 
      }

      _displayedRooms = filtered;
    });
  }

  // DIALOG CHỌN NGÀY 
  void _showDateFilterDialog(BuildContext context) {
    DateTimeRange? tempDateRange = _selectedDateRange;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setStateDialog) {
          String dateText = "No dates selected";
          if (tempDateRange != null) {
            String start = tempDateRange!.start.toIso8601String().split('T')[0];
            String end = tempDateRange!.end.toIso8601String().split('T')[0];
            dateText = "$start  ➜  $end";
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: const Text("Select Dates", style: TextStyle(fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.calendar_today, size: 20, color: AppTheme.accentColor),
                      const SizedBox(width: 10),
                      Text(dateText, style: const TextStyle(fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    OutlinedButton(
                      onPressed: () async {
                        final DateTimeRange? picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                          initialDateRange: tempDateRange,
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: AppTheme.accentColor, 
                                  onPrimary: Colors.white,
                                  onSurface: Colors.black,
                                ),
                              ),
                              child: child!,
                            );
                          }
                        );
                        if (picked != null) {
                          setStateDialog(() {
                            tempDateRange = picked;
                          });
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.accentColor,
                        side: const BorderSide(color: AppTheme.accentColor)
                      ),
                      child: const Text("Pick Dates"),
                    ),
                    if (tempDateRange != null)
                      TextButton.icon(
                        onPressed: () {
                           setStateDialog(() {
                            tempDateRange = null;
                          });
                        }, 
                        icon: const Icon(Icons.clear, size: 18, color: Colors.red),
                        label: const Text("Clear", style: TextStyle(color: Colors.red)),
                      )
                  ],
                )
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentColor),
                onPressed: () { 
                  setState(() {
                    _selectedDateRange = tempDateRange;
                  });
                  _fetchRooms(); 
                  Navigator.pop(context); 
                },
                child: const Text("Apply", style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        });
      },
    );
  }

  // FILTER & SORT
  void _showFilterSortDialog(BuildContext context) {
    RangeValues tempPriceRange = _priceRange;
    String tempSortOption = _sortOption;
    bool tempSortAscending = _sortAscending;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setStateDialog) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: const Text("Filter & Sort", style: TextStyle(fontWeight: FontWeight.bold)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Price Range", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 5),
                  Text("\$${tempPriceRange.start.round()} - \$${tempPriceRange.end.round()}", 
                       style: const TextStyle(color: AppTheme.accentColor, fontWeight: FontWeight.bold)),
                  RangeSlider(
                    values: tempPriceRange, 
                    min: 0, 
                    max: 1000, 
                    divisions: 20,
                    activeColor: AppTheme.accentColor,
                    labels: RangeLabels("\$${tempPriceRange.start.round()}", "\$${tempPriceRange.end.round()}"),
                    onChanged: (values) => setStateDialog(() => tempPriceRange = values),
                  ),

                  const Divider(height: 30),

                  const Text("Sort By", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  
                  _buildSortOptionItem("Default", "None", true, tempSortOption, tempSortAscending, (opt, asc) {
                    setStateDialog(() { tempSortOption = opt; tempSortAscending = asc; });
                  }),
                  _buildSortOptionItem("Price: Low to High", "Price", true, tempSortOption, tempSortAscending, (opt, asc) {
                    setStateDialog(() { tempSortOption = opt; tempSortAscending = asc; });
                  }),
                  _buildSortOptionItem("Price: High to Low", "Price", false, tempSortOption, tempSortAscending, (opt, asc) {
                    setStateDialog(() { tempSortOption = opt; tempSortAscending = asc; });
                  }),
                  _buildSortOptionItem("Capacity: Low to High", "Capacity", true, tempSortOption, tempSortAscending, (opt, asc) {
                    setStateDialog(() { tempSortOption = opt; tempSortAscending = asc; });
                  }),
                   _buildSortOptionItem("Capacity: High to Low", "Capacity", false, tempSortOption, tempSortAscending, (opt, asc) {
                    setStateDialog(() { tempSortOption = opt; tempSortAscending = asc; });
                  }),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentColor),
                onPressed: () { 
                  setState(() {
                    _priceRange = tempPriceRange;
                    _sortOption = tempSortOption;
                    _sortAscending = tempSortAscending;
                  });
                  _filterRooms(); 
                  Navigator.pop(context); 
                },
                child: const Text("Apply", style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        });
      },
    );
  }

  Widget _buildSortOptionItem(String title, String option, bool ascending, 
      String currentOpt, bool currentAsc, Function(String, bool) onTap) {
    final isSelected = currentOpt == option && currentAsc == ascending;
    return InkWell(
      onTap: () => onTap(option, ascending),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: isSelected ? AppTheme.accentColor : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 10),
            Text(title, style: TextStyle(
              color: isSelected ? Colors.black : Colors.black87,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
            )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("ROOM FINDER", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        automaticallyImplyLeading: false,
        actions: [
          if (!authProvider.isAuthenticated)
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/login'),
              child: const Text("LOGIN", style: TextStyle(color: AppTheme.accentColor, fontWeight: FontWeight.bold)),
            )
          else
            IconButton(
              icon: const Icon(Icons.logout, color: AppTheme.accentColor),
              onPressed: () => authProvider.logout(),
            )
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 5))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (value) { _searchQuery = value; _filterRooms(); },
                    decoration: InputDecoration(
                      hintText: "Search name or type...",
                      prefixIcon: const Icon(Icons.search, color: AppTheme.accentColor),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: AppTheme.accentColor)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedType,
                      icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                      style: const TextStyle(color: Colors.black87, fontSize: 13),
                      items: ["All", "Standard", "Deluxe", "Suite", "Penthouse"]
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (value) { if (value != null) { setState(() { _selectedType = value; _filterRooms(); }); } },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  width: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: _selectedDateRange != null ? AppTheme.accentColor.withOpacity(0.1) : Colors.grey.shade100,
                      foregroundColor: _selectedDateRange != null ? AppTheme.accentColor : Colors.black87,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      side: BorderSide(color: _selectedDateRange != null ? AppTheme.accentColor : Colors.grey.shade300),
                    ),
                    onPressed: () => _showDateFilterDialog(context), 
                    child: const Icon(Icons.calendar_today, size: 20),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  width: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: (_sortOption != "None" || _priceRange.start > 0 || _priceRange.end < 1000) 
                          ? AppTheme.accentColor.withOpacity(0.1) : Colors.grey.shade100,
                      foregroundColor: (_sortOption != "None" || _priceRange.start > 0 || _priceRange.end < 1000) 
                          ? AppTheme.accentColor : Colors.black87,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      side: BorderSide(color: (_sortOption != "None" || _priceRange.start > 0 || _priceRange.end < 1000) 
                          ? AppTheme.accentColor : Colors.grey.shade300),
                    ),
                    onPressed: () => _showFilterSortDialog(context),
                    child: const Icon(Icons.tune, size: 20),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _displayedRooms.isEmpty
                ? const Center(child: Text("No rooms found.", style: TextStyle(color: Colors.grey)))
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _displayedRooms.length,
              itemBuilder: (context, index) {
                final room = _displayedRooms[index];
                return _buildRoomCardDesign(context, room, authProvider);
              },
            ),
          ),
        ],
      ),
    );
  }

  // BẤM VÀO PHÒNG ĐỂ XEM CHI TIẾT 
  Widget _buildRoomCardDesign(BuildContext context, Room room, AuthProvider auth) {
    return GestureDetector( // Bọc GestureDetector để bắt sự kiện tap
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => RoomDetailScreen(room: room)), // Chuyển sang màn hình chi tiết
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                  child: Image.network(
                    room.imageUrl, height: 200, width: double.infinity, fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => Container(
                      height: 200,
                      color: Colors.grey[200],
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [Icon(Icons.image_not_supported, size: 40, color: Colors.grey), SizedBox(height: 5), Text("Image Unavailable", style: TextStyle(color: Colors.grey))],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10, right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), borderRadius: BorderRadius.circular(8)),
                    child: const Row(children: [Icon(Icons.star, size: 14, color: AppTheme.accentColor), SizedBox(width: 4), Text("5.0", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))])
                  ),
                )
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(room.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                  const SizedBox(height: 5),
                  Text("${room.type} • Max ${room.capacity} Guests", style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                  const SizedBox(height: 15),
                  const Divider(),
                  const SizedBox(height: 10),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text("\$${room.price.toStringAsFixed(0)}", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.accentColor)),
                          const Text("/ night", style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ]),
                      ElevatedButton(
                        onPressed: () {
                          if (auth.isAuthenticated) {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => BookingScreen(room: room)));
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please login to book a room")));
                            Navigator.pushNamed(context, '/login');
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                        child: const Text("Book Now", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}