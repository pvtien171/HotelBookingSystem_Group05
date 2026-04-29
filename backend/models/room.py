from sqlalchemy import Column, Integer, String, Float, Text, Enum, ForeignKey, DECIMAL, Table
from sqlalchemy.orm import relationship
from config import Base

room_amenity_association = Table(
    'room_amenity',
    Base.metadata,
    Column('room_id', Integer, ForeignKey('Room.room_id'), primary_key=True),
    Column('amenity_id', Integer, ForeignKey('Amenity.amenity_id'), primary_key=True)
)

class Amenity(Base):
    __tablename__ = "Amenity"
    
    amenity_id = Column(Integer, primary_key=True, index=True)
    name = Column("amenity_name", String(100), nullable=False)

    # Quan hệ ngược (nếu cần truy vấn: tiện nghi này có ở những phòng nào)
    rooms = relationship("Room", secondary=room_amenity_association, back_populates="amenities")

class RoomType(Base):
    __tablename__ = "Room_type"
    
    room_type_id = Column(Integer, primary_key=True, index=True)
    type_name = Column(String(50), nullable=False)
    description = Column(Text)

    # Quan hệ ngược: Một loại phòng có nhiều phòng
    rooms = relationship("Room", back_populates="room_type")

class Room(Base):
    __tablename__ = "Room"

    room_id = Column(Integer, primary_key=True, index=True)
    room_name = Column(String(50), nullable=False)
    price_per_night = Column(DECIMAL(10, 2), nullable=False)
    min_capacity = Column(Integer, nullable=False)
    max_capacity=Column(Integer, nullable=False)
    room_size = Column(Float)
    cancellation_policy = Column(Text)
    status = Column(Enum('available', 'booked', 'maintenance'), default='available')
    number_of_views = Column(Integer, default=0)
    number_of_bookings = Column(Integer, default=0)
    description = Column(Text)
    image_url = Column(String(255), nullable=False)
    # Khóa ngoại trỏ đến bảng Room_type
    room_type_id = Column(Integer, ForeignKey("Room_type.room_type_id"))

    room_type = relationship("RoomType", back_populates="rooms") 

    # Quan hệ với bảng ảnh
    images = relationship("RoomImage", back_populates="room")

    # Quan hệ với bảng tiện nghi (many-to-many)
    amenities = relationship("Amenity", secondary=room_amenity_association, back_populates="rooms")

    # Quan hệ với bảng Booking (one-to-many)
    bookings = relationship("Booking", back_populates="room")

class RoomImage(Base):
    __tablename__ = "Room_image"

    image_id = Column(Integer, primary_key=True, index=True)
    image_url = Column(String(255), nullable=False)
    room_id = Column(Integer, ForeignKey("Room.room_id"))

    room = relationship("Room", back_populates="images")