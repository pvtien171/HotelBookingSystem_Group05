from fastapi import FastAPI
from routers import auth_router, room_router, admin_router, booking_router, contact_router
from fastapi.middleware.cors import CORSMiddleware

from config import engine, Base

# import tất cả model để SQLAlchemy nhận diện
from models import user, room, booking

app = FastAPI(title="Hotel Booking System API")

# Cấu hình CORS cho Flutter
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# test kết nối database
try:
    with engine.connect() as conn:
        print("✅ CONNECT DATABASE SUCCESS")
except Exception as e:
    print("❌ CONNECT DATABASE FAIL:", e)

# ⚠️ TẠO BẢNG TRONG MYSQL
Base.metadata.create_all(bind=engine)

# Đăng ký các Router
app.include_router(auth_router.router, prefix="/api/auth", tags=["Auth"])
app.include_router(room_router.router, prefix="/api/rooms", tags=["Rooms"])
app.include_router(admin_router.router, prefix="/api/admin", tags=["Admin"])
app.include_router(booking_router.router, prefix="/api/bookings", tags=["Bookings"])
app.include_router(contact_router.router, prefix="/api/contact", tags=["Contact"])

@app.get("/")
def read_root():
    return {"message": "Hotel Booking API is running"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)