from pydantic import BaseModel
from datetime import date, datetime
from typing import Optional

# 1. Schema con: Chỉ lấy những thông tin cần thiết của Phòng
class BookingRoomResponse(BaseModel):
    room_id: int
    room_name: str
    # image_url: Optional[str] = None 

    class Config:
        from_attributes = True # Cho phép đọc từ SQLAlchemy model

# 2. Schema trả về đầy đủ cho Booking
class BookingResponse(BaseModel):
    booking_id: int
    check_in_date: date
    check_out_date: date
    number_of_guests: int
    total_price: float
    status: str
    special_request: Optional[str]
    payment_method: str
    created_at: Optional[datetime]
    
    room_id: int
    
    # Nhúng object Room vào JSON trả về
    room: Optional[BookingRoomResponse] = None 

    class Config:
        from_attributes = True

# 3. Schema Input 
class BookingCreate(BaseModel):
    user_id: int
    room_id: int
    check_in_date: date
    check_out_date: date
    number_of_guests: int
    total_price: float
    special_request: Optional[str] = ""
    payment_method: str = "Pay at Hotel"