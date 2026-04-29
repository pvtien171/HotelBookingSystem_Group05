from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session, joinedload
from typing import List
from datetime import date, datetime, timedelta
from config import get_db
from models.booking import Booking
from models.room import Room
from schemas.booking import BookingCreate, BookingResponse 
from sqlalchemy import and_

router = APIRouter(
    tags=["Bookings"]
)

@router.post("/")
def create_booking(booking: BookingCreate, db: Session = Depends(get_db)):
    # 1. Kiểm tra phòng available
    overlapping_booking = db.query(Booking).filter(
        Booking.room_id == booking.room_id,
        Booking.status != 'cancelled',
        and_(
            Booking.check_in_date < booking.check_out_date, 
            Booking.check_out_date > booking.check_in_date  
        )
    ).first()
    
    if overlapping_booking:
        raise HTTPException(
            status_code=400,
            detail=f"Room is not available."
        )

    p_status = "Paid" if booking.payment_method in ["Credit Card", "E-Wallet"] else "Pending"

    # 2. Tạo Booking mới
    new_booking = Booking(
        user_id=booking.user_id,
        room_id=booking.room_id,
        check_in_date=booking.check_in_date,
        check_out_date=booking.check_out_date,
        number_of_guests=booking.number_of_guests,
        total_price=booking.total_price,
        special_request=booking.special_request,
        status="newly booked", 
        payment_method=booking.payment_method,
        payment_status=p_status,
        created_at=datetime.utcnow()
    )
    
    db.add(new_booking)
    db.commit()
    db.refresh(new_booking)
    
    return {"status": "success", "booking_id": new_booking.booking_id}

@router.get("/user/{user_id}", response_model=List[BookingResponse])
def get_user_bookings(user_id: int, db: Session = Depends(get_db)):
    bookings = db.query(Booking).options(joinedload(Booking.room))\
                 .filter(Booking.user_id == user_id)\
                 .order_by(Booking.booking_id.desc())\
                 .all()
    
    # Logic update trạng thái 
    for b in bookings:
        if b.status == "newly booked":
            time_diff = datetime.utcnow() - b.created_at
            if time_diff.total_seconds() > 60: # Quá 60 giây
                b.status = "confirmed"
                db.add(b)
    db.commit() 
    
    return bookings

@router.put("/{booking_id}/cancel")
def cancel_booking(booking_id: int, db: Session = Depends(get_db)):
    booking = db.query(Booking).filter(Booking.booking_id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found")
    
    # 1. Kiểm tra trạng thái hiện tại
    if booking.status != "newly booked":
        raise HTTPException(
            status_code=400, 
            detail=f"Cannot cancel. Booking status is '{booking.status}'. Only 'newly booked' can be cancelled."
        )

    # 2. Kiểm tra thời gian
    now = datetime.utcnow()
    time_difference = now - booking.created_at
    
    if time_difference.total_seconds() > 30 * 60:
        booking.status = "confirmed"
        db.commit()
        raise HTTPException(
            status_code=400, 
            detail="Cancellation period expired (30 minutes). Your booking is now confirmed."
        )

    # 3. Hủy phòng
    booking.status = "cancelled"
    if booking.payment_status == "Paid":
        booking.payment_status = "Refunded"

    db.commit()
    return {"status": "success", "message": "Booking cancelled successfully"}