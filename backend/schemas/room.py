from pydantic import BaseModel
from typing import List, Optional

# Sub-schemas 
class AmenityBase(BaseModel):
    amenity_id: int
    name: str  
    # icon_url: Optional[str] = None 

    class Config:
        from_attributes = True

class RoomImageBase(BaseModel):
    image_id: int
    image_url: str

    class Config:
        from_attributes = True

class RoomTypeBase(BaseModel):
    room_type_id: int
    type_name: str
    description: Optional[str] = None

    class Config:
        from_attributes = True

# SCHEMA CHO LIST (HOME SCREEN)
class RoomListResponse(BaseModel):
    room_id: int
    room_name: str
    price_per_night: float
    min_capacity: int
    max_capacity: Optional[int] = 4
    room_size: Optional[float] = 0.0
    status: Optional[str] = "available"
    description: Optional[str] = None
    number_of_views: int = 0
    number_of_bookings: int = 0

    # Quan hệ
    room_type: Optional[RoomTypeBase] = None
    images: List[RoomImageBase] = []
    amenities: List[AmenityBase] = []

    class Config:
        from_attributes = True

# SCHEMA CHO DETAIL 
class RoomDetailResponse(BaseModel):
    room_id: int
    room_name: str
    price_per_night: float
    min_capacity: int
    max_capacity: Optional[int] = 4
    room_size: Optional[float] = 0.0
    status: Optional[str] = "available"
    description: Optional[str] = None
    
    number_of_views: int = 0
    number_of_bookings: int = 0
    
    room_type: Optional[RoomTypeBase] = None
    images: List[RoomImageBase] = []
    amenities: List[AmenityBase] = []

    class Config:
        from_attributes = True