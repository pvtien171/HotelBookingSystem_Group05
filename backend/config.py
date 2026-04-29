from sqlalchemy import create_engine
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker

# URL kết nối MySQL (Thay đổi password nếu cần)
DATABASE_URL = "mysql+pymysql://root:066206012325@127.0.0.1/hotel_booking"
engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

print("DB URL:", DATABASE_URL)