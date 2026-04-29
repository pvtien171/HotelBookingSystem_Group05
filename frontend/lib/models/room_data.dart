class Room {
  final int id;
  final String name;
  final String type; // Standard, Deluxe, Suite, Penthouse
  final double price;
  final int capacity;
  final String imageUrl;
  final String description;
  final double size;
  final String cancellationPolicy;
  final String status; 
  final int views;    
  final int bookings;  
  final List<String> amenities; 

  Room({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    required this.capacity,
    required this.imageUrl,
    this.description = "",
    this.size = 0.0,
    this.cancellationPolicy = "Free cancellation up to 24 hours before check-in",
    this.status = "available",
    this.views = 0,
    this.bookings = 0,
    this.amenities = const [], // Mặc định là rỗng
  });

  // HÀM CHUYỂN JSON TỪ BACKEND -> DART OBJECT 
  factory Room.fromJson(Map<String, dynamic> json) {
    // 1. Xử lý Ảnh
    String img = 'https://via.placeholder.com/300';
    if (json['images'] != null && (json['images'] as List).isNotEmpty) {
      img = json['images'][0]['image_url'] ?? img;
    } else if (json['image_url'] != null) {
       // Fallback nếu API trả về dạng flat string
       img = json['image_url'];
    }

    // 2. Xử lý Loại phòng
    String typeName = "Standard"; 
    if (json['room_type'] != null) {
      typeName = json['room_type']['type_name'] ?? "Standard";
    }

    // 3. Xử lý Amenities
    List<String> amList = [];
    if (json['amenities'] != null) {
      // Backend trả về: [{"amenity_id": 1, "name": "Wifi"}, ...]
      // Ta cần lấy ra ["Wifi", ...]
      amList = (json['amenities'] as List)
          .map((e) => e['name'].toString())
          .toList();
    }

    // 4. Parse dữ liệu an toàn
    return Room(
      id: json['room_id'] ?? 0,
      name: json['room_name'] ?? "Unknown Room",
      type: typeName, 
      price: double.tryParse(json['price_per_night'].toString()) ?? 0.0,
      capacity: json['max_capacity'] ?? json['min_capacity'] ?? 2,
      imageUrl: img,
      description: json['description'] ?? "",
      size: double.tryParse(json['room_size'].toString()) ?? 0.0,
      
      // Map các trường bổ sung
      cancellationPolicy: json['cancellation_policy'] ?? "Non-refundable",
      status: json['status'] ?? "available",
      
      // Map đúng tên trường từ API Backend
      views: json['number_of_views'] ?? 0,
      bookings: json['number_of_bookings'] ?? 0,
      
      // Gán danh sách tiện nghi đã xử lý
      amenities: amList, 
    );
  }
}