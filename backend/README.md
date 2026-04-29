# RoomFinder - Hotel Booking App

A cross-platform hotel booking application featuring interfaces for both Clients and Administrators.

## Key Features

### Client
- Account Registration and Login.
- Browse room listings and view detailed information including images, amenities, and pricing.
- Room booking by date.
- Payment support for Cash, Visa/Mastercard, and E-Wallets.
- View booking history. 
- View and edit account profile information.

### Administrator
- Dashboard: Quick statistics and system overview.
- Room Management: Add, delete, and edit room details.
- Booking Management: View booking lists, payment status, and payment methods.
- User Management: Manage system users.
- Revenue Report: Revenue reporting and charts.

## Technology Stack

- Frontend: Flutter (Dart)
- State Management: Provider
- Networking: Dio
- Storage: Flutter Secure Storage (Token management)
- Backend: Python (FastAPI)
- Database: MySQL

## Installation and Setup

### Prerequisites
- Flutter SDK (Latest version)
- Python 3.x
- MySQL Server
- Visual Studio Code or Android Studio

### 1. Backend Setup

1. Navigate to the backend directory:
   ```bash
   cd HotelBookingSystem/backend
   ```

2. Create a virtual environment:
   ```bash
   python -m venv venv
   # Windows:
   .\venv\Scripts\activate
   # Mac/Linux:
   source venv/bin/activate
   ```

3. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```

4. Database Configuration:
   - Create a MySQL database named: hotel_booking
   - Update connection details in the .env or config.py file.

5. Run the Server:
   ```bash
   uvicorn main:app --reload
   ```
   The server will be available at: http://127.0.0.1:8000

### 2. Frontend Setup

1. Navigate to the frontend directory:
   ```bash
   cd HotelBookingSystem/frontend
   ```

2. Install Flutter dependencies:
   ```bash
   flutter pub get
   ```

3. Configuration:
   Open the service files (e.g., lib/data/services/booking_service.dart) and update the baseUrl according to your target device:
   - Android Emulator: http://10.0.2.2:8000
   - iOS Simulator: http://localhost:8000
   - Physical Device: http://<YOUR_LOCAL_IP>:8000

4. Run the Application:
   ```bash
   flutter run
   ```
