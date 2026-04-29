from sqlalchemy import Column, Integer, Date, DECIMAL, String, ForeignKey, Enum, DateTime 
from sqlalchemy.orm import relationship
from config import Base
from datetime import datetime

class Booking(Base):
    __tablename__ = "Booking"

    booking_id = Column(Integer, primary_key=True, index=True)
    check_in_date = Column(Date, nullable=False)
    check_out_date = Column(Date, nullable=False)
    number_of_guests = Column(Integer, nullable=False)
    total_price = Column(DECIMAL(10, 2), nullable=False)
    status = Column(Enum(
        'newly booked', 
        'confirmed', 
        'currently staying', 
        'completed', 
        'cancelled'
    ), default='newly booked')
    special_request = Column(String(255))

    created_at = Column(DateTime, default=datetime.utcnow)
    
    # Khóa ngoại
    user_id = Column(Integer, ForeignKey("User.user_id"))
    room_id = Column(Integer, ForeignKey("Room.room_id"))

    # Quan hệ (Optional)
    user = relationship("User")
    room = relationship("Room")
    # Payment Method
    payment_method = Column(String(50), default="Pay at Hotel") # Credit Card, E-Wallet, Pay at Hotel
    payment_status = Column(String(50), default="Pending") # Pending, Paid, Refunded