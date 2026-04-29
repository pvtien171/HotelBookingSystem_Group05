from sqlalchemy import Column, Integer, String, Date, Enum, DateTime
from config import Base
from sqlalchemy.sql import func

# Ánh xạ bảng Admin trong MySQL
class Admin(Base):
    __tablename__ = "Admin"

    admin_id = Column(Integer, primary_key=True, index=True)
    username = Column(String(50), unique=True, nullable=False)
    password = Column(String(255), nullable=False)
    role = Column(String(20), default="admin")

# Ánh xạ bảng User trong MySQL
class User(Base):
    __tablename__ = "User"

    user_id = Column(Integer, primary_key=True, index=True)
    full_name = Column(String(100), nullable=False)
    date_of_birth = Column(Date)
    gender = Column(Enum('Male', 'Female', 'Other'))
    address = Column(String(255))
    phone = Column(String(15))
    email = Column(String(100), unique=True, nullable=False)
    password = Column(String(255), nullable=False)
    status = Column(String(20), default="active")
    role = Column(String(20), default="user")
    created_at = Column(DateTime(timezone=True), server_default=func.now())