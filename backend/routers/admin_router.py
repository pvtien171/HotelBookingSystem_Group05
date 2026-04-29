from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session, joinedload
from config import get_db
from models.room import Room, RoomType, Amenity
from models.booking import Booking
from models.user import User
from pydantic import BaseModel
from sqlalchemy import func, case, or_ # [NEW] Import thêm các hàm này
from datetime import datetime, timedelta, date
from typing import Optional, List 

router = APIRouter()

# --- Schemas ---

class RoomCreate(BaseModel):
    room_name: str
    room_type_id: int
    price_per_night: float
    description: str = ""
    min_capacity: int
    max_capacity: int
    image_url: str = ""
    room_size: float = 0
    status: str = "available"
    amenity_ids: List[int] = [] 

class RoomUpdate(BaseModel):
    room_name: Optional[str] = None
    price_per_night: Optional[float] = None
    image_url: Optional[str] = None
    description: Optional[str] = None
    status: Optional[str] = None
    min_capacity: Optional[int] = None
    max_capacity: Optional[int] = None
    amenity_ids: Optional[List[int]] = None 

class UserCreateAdmin(BaseModel):
    full_name: str
    email: str
    phone: Optional[str] = None
    password: str
    role: str = "user" 
    status: str = "active"

class UserUpdateAdmin(BaseModel):
    full_name: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    role: Optional[str] = None
    status: Optional[str] = None
    password: Optional[str] = None 

class BookingStatusUpdate(BaseModel):
    status: str 
    payment_status: Optional[str] = None 

# USER MANAGEMENT

@router.get("/users")
def get_all_users(
    search: Optional[str] = None, 
    db: Session = Depends(get_db)
):
    """
    Lấy danh sách user kèm thống kê booking & chi tiêu.
    Hỗ trợ tìm kiếm theo tên hoặc email.
    """
    # Query Join để tính toán
    query = db.query(
        User,
        func.count(Booking.booking_id).label("booking_count"),
        func.sum(case((Booking.status != 'cancelled', Booking.total_price), else_=0)).label("total_spending")
    ).outerjoin(Booking, User.user_id == Booking.user_id)

    # Logic Tìm kiếm
    if search:
        search_term = f"%{search}%"
        query = query.filter(
            or_(
                User.full_name.ilike(search_term),
                User.email.ilike(search_term)
            )
        )

    # Group by User để tính toán đúng
    results = query.group_by(User.user_id).all()

    # Format dữ liệu trả về JSON 
    users_data = []
    for user, b_count, t_spending in results:
        u_dict = {
            "user_id": user.user_id,
            "full_name": user.full_name,
            "email": user.email,
            "phone": user.phone,
            "role": user.role,
            "status": user.status,
            "created_at": user.created_at,
            "booking_count": b_count or 0,
            "total_spending": t_spending or 0.0
        }
        users_data.append(u_dict)
    
    return users_data

@router.post("/users")
def create_user_admin(user_data: UserCreateAdmin, db: Session = Depends(get_db)):
    """Admin tạo user mới (Plain Text Password)"""
    # Check email trùng
    if db.query(User).filter(User.email == user_data.email).first():
        raise HTTPException(status_code=400, detail="Email already registered")
    
    # Lưu password dạng text thường
    new_user = User(
        full_name=user_data.full_name,
        email=user_data.email,
        phone=user_data.phone,
        password=user_data.password, 
        role=user_data.role,
        status=user_data.status
    )
    db.add(new_user)
    db.commit()
    return {"status": "success", "message": "User created successfully"}

@router.put("/users/{user_id}")
def update_user_admin(user_id: int, user_data: UserUpdateAdmin, db: Session = Depends(get_db)):
    """Admin cập nhật user (Info, Role, Status, Password)"""
    user = db.query(User).filter(User.user_id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    if user_data.full_name: user.full_name = user_data.full_name
    if user_data.email: user.email = user_data.email
    if user_data.phone: user.phone = user_data.phone
    if user_data.role: user.role = user_data.role
    if user_data.status: user.status = user_data.status
    
    # Đổi password dạng text thường
    if user_data.password:
        user.password_hash = user_data.password
        
    db.commit()
    return {"status": "success", "message": "User updated"}

@router.delete("/users/{user_id}")
def delete_user_admin(user_id: int, db: Session = Depends(get_db)):
    """Xóa user (Chặn nếu đang có booking active)"""
    user = db.query(User).filter(User.user_id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    # Kiểm tra ràng buộc dữ liệu
    has_active_booking = db.query(Booking).filter(
        Booking.user_id == user_id,
        Booking.status.in_(['newly booked', 'confirmed', 'currently staying'])
    ).first()
    
    if has_active_booking:
        raise HTTPException(status_code=400, detail="Cannot delete user with active bookings.")
        
    db.delete(user)
    db.commit()
    return {"status": "success", "message": "User deleted"}

# ROOM MANAGEMENT

@router.post("/rooms")
def create_room(room: RoomCreate, db: Session = Depends(get_db)):
    new_room = Room(
        room_name=room.room_name,
        room_type_id=room.room_type_id,
        price_per_night=room.price_per_night,
        description=room.description,
        room_size=room.room_size,
        min_capacity=room.min_capacity,
        max_capacity=room.max_capacity,
        image_url=room.image_url,
        status=room.status
    )
    if room.amenity_ids:
        amenities = db.query(Amenity).filter(Amenity.amenity_id.in_(room.amenity_ids)).all()
        new_room.amenities = amenities 

    db.add(new_room)
    db.commit()
    db.refresh(new_room)
    return {"status": "success", "room_id": new_room.room_id}

@router.put("/rooms/{room_id}")
def update_room(room_id: int, room_data: RoomUpdate, db: Session = Depends(get_db)):
    room = db.query(Room).filter(Room.room_id == room_id).first()
    if not room:
        raise HTTPException(status_code=404, detail="Room not found")
    
    if room_data.room_name is not None: room.room_name = room_data.room_name
    if room_data.price_per_night is not None: room.price_per_night = room_data.price_per_night
    if room_data.image_url is not None: room.image_url = room_data.image_url
    if room_data.description is not None: room.description = room_data.description
    if room_data.status is not None: room.status = room_data.status
    if room_data.min_capacity is not None: room.min_capacity = room_data.min_capacity
    if room_data.max_capacity is not None: room.max_capacity = room_data.max_capacity
    
    if room_data.amenity_ids is not None:
        amenities = db.query(Amenity).filter(Amenity.amenity_id.in_(room_data.amenity_ids)).all()
        room.amenities = amenities 
    
    db.commit()
    return {"status": "success", "message": "Room updated"}

@router.delete("/rooms/{room_id}")
def delete_room(room_id: int, db: Session = Depends(get_db)):
    room = db.query(Room).filter(Room.room_id == room_id).first()
    if not room:
        raise HTTPException(status_code=404, detail="Room not found")
    
    active_statuses = ['newly booked', 'confirmed', 'currently staying']
    active_booking = db.query(Booking).filter(
        Booking.room_id == room_id, 
        Booking.status.in_(active_statuses)
    ).first()

    if active_booking:
        raise HTTPException(status_code=400, detail="Cannot delete room. There are active bookings (booked/staying).")

    db.delete(room)
    db.commit()
    return {"status": "success", "message": "Room deleted"}

# BOOKING & REVENUE MANAGEMENT

@router.get("/stats")
def get_dashboard_stats(db: Session = Depends(get_db)):
    total_users = db.query(User).count()
    total_bookings = db.query(Booking).count()
    total_rooms = db.query(Room).count()
    revenue_statuses = ['confirmed', 'currently staying', 'completed']
    revenue = db.query(func.sum(Booking.total_price)).filter(
        Booking.status.in_(revenue_statuses)
    ).scalar() or 0.0
    return {
        "total_users": total_users,
        "total_bookings": total_bookings,
        "total_rooms": total_rooms,
        "revenue": revenue
    }

@router.get("/bookings")
def get_all_bookings(
    search: Optional[str] = None,
    db: Session = Depends(get_db)
):
    query = db.query(Booking).options(
        joinedload(Booking.user), 
        joinedload(Booking.room)
    )
    if search:
        search_term = f"%{search}%"
        query = query.join(User).filter(
            or_(
                User.full_name.ilike(search_term),
                User.email.ilike(search_term)
            )
        )
    bookings = query.order_by(Booking.booking_id.desc()).all()
    return bookings

@router.put("/bookings/{booking_id}/status")
def update_booking_status(booking_id: int, status_update: BookingStatusUpdate, db: Session = Depends(get_db)):
    booking = db.query(Booking).filter(Booking.booking_id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")
    
    booking.status = status_update.status
    if status_update.payment_status:
        booking.payment_status = status_update.payment_status
    
    db.commit()
    return {"status": "success", "message": f"Booking status updated to {status_update.status}"}

@router.get("/revenue-chart")
def get_revenue_chart(days: int = 7, db: Session = Depends(get_db)):
    start_date = date.today() - timedelta(days=days)
    revenue_statuses = ['confirmed', 'currently staying', 'completed']
    results = db.query(
        Booking.check_in_date, 
        func.sum(Booking.total_price).label('total')
    ).filter(
        Booking.check_in_date >= start_date,
        Booking.status.in_(revenue_statuses)
    ).group_by(Booking.check_in_date).all()
    data = []
    for r in results:
        data.append({
            "date": r.check_in_date.strftime("%Y-%m-%d"),
            "value": r.total
        })
    return data

@router.get("/revenue-transactions")
def get_revenue_transactions(days: int = 7, db: Session = Depends(get_db)):
    start_date = date.today() - timedelta(days=days)
    bookings = db.query(Booking).options(
        joinedload(Booking.user),
        joinedload(Booking.room)
    ).filter(
        Booking.check_in_date >= start_date
    ).order_by(Booking.check_in_date.desc()).all()
    return bookings