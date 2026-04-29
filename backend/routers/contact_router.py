from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

router = APIRouter()

class ContactMessage(BaseModel):
    name: str
    email: str
    phone: str
    subject: str
    message: str

@router.post("/")
def send_contact_message(msg: ContactMessage):
    print(f"New Contact Message from {msg.name}: {msg.subject} - {msg.message}")
    return {"status": "success", "message": "Message sent successfully!"}