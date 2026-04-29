from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session, joinedload
from sqlalchemy import asc, desc, and_, not_
from typing import List, Optional
from datetime import date 

# Import DB
from config import get_db
# Import Models
from models.room import Room, RoomType
from models.booking import Booking 

# Import Schemas
from schemas.room import RoomListResponse, RoomDetailResponse

router = APIRouter(
    tags=["Rooms"]
)

# 1. VIEW AND SEARCH ROOMS
@router.get("/", response_model=List[RoomListResponse])
def get_rooms(
    skip: int = 0, 
    limit: int = 10,
    search: Optional[str] = None,
    sort_by: Optional[str] = Query(None, description="price | capacity"),
    order: Optional[str] = Query("asc", description="asc | desc"),
    check_in: Optional[date] = Query(None),
    check_out: Optional[date] = Query(None),
    db: Session = Depends(get_db)
):
    query = db.query(Room).options(
        joinedload(Room.room_type),
        joinedload(Room.images),
        joinedload(Room.amenities)
    )

    # 1. Filter Date
    if check_in and check_out:
        booked_rooms_subquery = db.query(Booking.room_id).filter(
            and_(
                Booking.check_in_date < check_out,  
                Booking.check_out_date > check_in,
                Booking.status != 'cancelled' 
            )
        ).subquery()
        query = query.filter(Room.room_id.notin_(booked_rooms_subquery))

    # 2. Filter Search
    if search:
        search_term = f"%{search}%"
        query = query.join(RoomType).filter(
            (Room.room_name.ilike(search_term)) | 
            (RoomType.type_name.ilike(search_term))
        )

    # 3. Sort
    if sort_by:
        sort_column = None
        if sort_by == "price":
            sort_column = Room.price_per_night
        elif sort_by == "capacity":
            sort_column = Room.min_capacity 
        
        if sort_column is not None:
            if order == "desc":
                query = query.order_by(desc(sort_column))
            else:
                query = query.order_by(asc(sort_column))

    rooms = query.offset(skip).limit(limit).all()
    return rooms

# 2. VIEW ROOM DETAILS
@router.get("/{room_id}", response_model=RoomDetailResponse)
def get_room_detail(room_id: int, db: Session = Depends(get_db)):
    # 1. Lấy thông tin phòng
    room = db.query(Room).options(
        joinedload(Room.room_type),
        joinedload(Room.images),
        joinedload(Room.amenities)
    ).filter(Room.room_id == room_id).first()

    if not room:
        raise HTTPException(status_code=404, detail="Room not found")

    # 2. Tính toán số liệu thực tế
    real_booking_count = db.query(Booking).filter(
        Booking.room_id == room_id,
        Booking.status != 'cancelled'
    ).count()

    # 3. Cập nhật Model
    room.number_of_views += 1
    room.number_of_bookings = real_booking_count 
    
    # 4. Lưu vào Database
    db.add(room)  # Báo hiệu cho session biết object đã thay đổi
    db.commit()   # Ghi xuống DB
    db.refresh(room) # Lấy lại dữ liệu mới nhất từ DB

    # [AN TOÀN] Gán lại giá trị lần nữa để chắc chắn API trả về số đúng
    # (Phòng trường hợp db.refresh chưa kịp cập nhật hoặc trigger DB can thiệp)
    room.number_of_bookings = real_booking_count

    return room