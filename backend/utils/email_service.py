import os
from fastapi_mail import FastMail, MessageSchema, ConnectionConfig, MessageType
from pydantic import EmailStr, BaseModel
from dotenv import load_dotenv
from typing import List

load_dotenv() # Load biến môi trường từ file .env

class EmailSchema(BaseModel):
    email: List[EmailStr]

conf = ConnectionConfig(
    MAIL_USERNAME = os.getenv("MAIL_USERNAME"),
    MAIL_PASSWORD = os.getenv("MAIL_PASSWORD"),
    MAIL_FROM = os.getenv("MAIL_FROM"),
    MAIL_PORT = int(os.getenv("MAIL_PORT", 587)),
    MAIL_SERVER = os.getenv("MAIL_SERVER"),
    MAIL_STARTTLS = True,
    MAIL_SSL_TLS = False,
    USE_CREDENTIALS = True,
    VALIDATE_CERTS = True
)

async def send_reset_password_email(email_to: str, new_password: str):
    html = f"""
    <h3>Hotel Booking System - Password Reset</h3>
    <p>Hello,</p>
    <p>We received a request to reset your password.</p>
    <p>Your temporary password is: <strong>{new_password}</strong></p>
    <p>Please login and change your password immediately.</p>
    <br>
    <p>Best Regards,</p>
    <p>Hotel Admin Team</p>
    """

    message = MessageSchema(
        subject="Password Reset Request",
        recipients=[email_to],
        body=html,
        subtype=MessageType.html
    )

    fm = FastMail(conf)
    await fm.send_message(message)

async def send_otp_email(email_to: str, otp: str):
    html = f"""
    <h3>Hotel Booking System - Email Verification</h3>
    <p>You requested to change your email address.</p>
    <p>Your OTP code is: <strong style="font-size: 20px; color: #D4AF37;">{otp}</strong></p>
    <p>This code will expire in 5 minutes.</p>
    """

    message = MessageSchema(
        subject="Your OTP Code",
        recipients=[email_to],
        body=html,
        subtype=MessageType.html
    )

    fm = FastMail(conf)
    await fm.send_message(message)