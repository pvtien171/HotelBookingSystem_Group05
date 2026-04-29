from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from config import get_db
from models.user import User, Admin 
from typing import Optional
from utils.email_service import send_reset_password_email, send_otp_email
import random
import string

router = APIRouter()

class ForgotPasswordRequest(BaseModel):
    email: str

# Schema cho dữ liệu gửi lên từ Client
class LoginRequest(BaseModel):
    username_or_email: str
    password: str

class RegisterRequest(BaseModel):
    full_name: str
    email: str
    phone: str
    password: str

class UserUpdate(BaseModel):
    full_name: Optional[str] = None
    phone: Optional[str] = None
    address: Optional[str] = None
    password: Optional[str] = None 
    gender: Optional[str] = None

# class EmailChangeRequest(BaseModel):
#     new_email: str

# class EmailVerifyRequest(BaseModel):
#     new_email: str
#     otp: str
# otp_storage = {}   //CHANGE EMAIL FUNC

class ChangePasswordRequest(BaseModel):
    old_password: str
    new_password: str

@router.post("/register")
def register(request: RegisterRequest, db: Session = Depends(get_db)):
    # 1. Check email tồn tại
    existing_user = db.query(User).filter(User.email == request.email).first()
    if existing_user:
        raise HTTPException(status_code=400, detail="Email already registered")
    
    # 2. Tạo user mới
    new_user = User(
        full_name=request.full_name,
        email=request.email,
        phone=request.phone,
        password=request.password, 
    )
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    
    return {"status": "success", "message": "Account created successfully"}

@router.post("/login")
def login(request: LoginRequest, db: Session = Depends(get_db)):
    # Admin check
    admin = db.query(Admin).filter(Admin.username == request.username_or_email, Admin.password == request.password).first()
    if admin:
        return {"status": "success", "role": "admin", "user_id": admin.admin_id, "name": admin.username}

    # User check
    user = db.query(User).filter(User.email == request.username_or_email, User.password == request.password).first()
    if user:
        if user.status == 'inactive':
            raise HTTPException(status_code=403, detail="Your account has been banned. Contact admin.")
        return {"status": "success", "role": "customer", "user_id": user.user_id, "name": user.full_name}
        
    raise HTTPException(status_code=401, detail="Invalid credentials")

# 1. API Lấy thông tin Profile
@router.get("/profile/{user_id}")
def get_profile(user_id: int, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.user_id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user

# 2. API Cập nhật Profile
@router.put("/profile/{user_id}")
def update_profile(user_id: int, user_update: UserUpdate, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.user_id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    if user_update.full_name: user.full_name = user_update.full_name
    if user_update.phone: user.phone = user_update.phone
    if user_update.address: user.address = user_update.address
    if user_update.password: user.password = user_update.password 
    if user_update.gender: user.gender = user_update.gender
        
    db.commit()
    db.refresh(user)
    return {"status": "success", "message": "Profile updated"}

@router.post("/forgot-password")
async def forgot_password(request: ForgotPasswordRequest, db: Session = Depends(get_db)):
    # 1. Tìm user theo email
    user = db.query(User).filter(User.email == request.email).first()
    if not user:

        raise HTTPException(status_code=404, detail="Email not found")

    # 2. Tạo mật khẩu tạm thời (8 ký tự ngẫu nhiên)
    temp_password = ''.join(random.choices(string.ascii_letters + string.digits, k=8))
    
    # 3. Cập nhật mật khẩu mới vào DB
    user.password = temp_password 
    db.commit()
    
    # 4. Gửi email thật
    try:
        await send_reset_password_email(user.email, temp_password)
        return {"status": "success", "message": "Password sent to your email"}
    except Exception as e:
        print(f"Mail Error: {e}")
        raise HTTPException(status_code=500, detail="Failed to send email")

@router.post("/change-password/{user_id}")
def change_password(user_id: int, request: ChangePasswordRequest, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.user_id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    # 1. Kiểm tra mật khẩu cũ (Current Password)
    if user.password != request.old_password:
        # Trả về mã lỗi 400 và detail cụ thể để Frontend bắt được
        raise HTTPException(status_code=400, detail="Incorrect current password")
    
    # 2. Cập nhật mật khẩu mới
    user.password = request.new_password
    db.commit()
    
    return {"status": "success", "message": "Password changed successfully"}

# @router.post("/request-change-email")
# async def request_change_email(request: EmailChangeRequest, db: Session = Depends(get_db)):
#     # Check xem email mới đã tồn tại chưa
#     existing = db.query(User).filter(User.email == request.new_email).first()
#     if existing:
#         raise HTTPException(status_code=400, detail="Email already taken")
    
#     # Tạo OTP 6 số
#     otp = ''.join(random.choices(string.digits, k=6))
    
#     # Lưu OTP vào bộ nhớ tạm (Key là email mới)
#     otp_storage[request.new_email] = otp
    
#     # Gửi mail
#     try:
#         await send_otp_email(request.new_email, otp)
#         return {"status": "success", "message": "OTP sent to new email"}
#     except Exception as e:
#         print(e)
#         raise HTTPException(status_code=500, detail="Failed to send OTP")

# # --- API 2: XÁC THỰC OTP & CẬP NHẬT EMAIL ---
# @router.post("/verify-change-email/{user_id}")
# def verify_change_email(user_id: int, request: EmailVerifyRequest, db: Session = Depends(get_db)):
#     # 1. Kiểm tra OTP
#     stored_otp = otp_storage.get(request.new_email)
#     if not stored_otp or stored_otp != request.otp:
#         raise HTTPException(status_code=400, detail="Invalid or expired OTP")
    
#     # 2. Update User
#     user = db.query(User).filter(User.user_id == user_id).first()
#     if not user:
#         raise HTTPException(status_code=404, detail="User not found")
    
#     user.email = request.new_email
#     db.commit()
    
#     # Xóa OTP sau khi dùng
#     del otp_storage[request.new_email]
    
#     return {"status": "success", "message": "Email updated successfully"}