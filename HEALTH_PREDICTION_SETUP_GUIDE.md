# Health Prediction Application - Complete Setup Guide

This guide provides step-by-step instructions to set up and run the full-stack Health Prediction Application with Flutter frontend and Python FastAPI backend.

---

## 📋 Prerequisites

Before starting, ensure you have the following installed:

- **Python 3.8+** - [Download](https://www.python.org/downloads/)
- **PostgreSQL 12+** - [Download](https://www.postgresql.org/download/)
- **Flutter SDK** - [Download](https://flutter.dev/docs/get-started/install)
- **Git** (optional) - [Download](https://git-scm.com/)
- **VS Code or IDE** for development

### Verify Installations

```bash
python --version
psql --version
flutter --version
```

---

## 🗄️ Step 1: PostgreSQL Database Setup

### 1.1 Start PostgreSQL Service

**Windows:**
```bash
# PostgreSQL usually starts as a service
# Check Services app or use psql directly
```

**macOS:**
```bash
brew services start postgresql
```

**Linux:**
```bash
sudo systemctl start postgresql
```

### 1.2 Connect to PostgreSQL

```bash
psql -U postgres
```

When prompted, enter your PostgreSQL password (default is often `postgres`).

### 1.3 Create Database (if not exists)

```sql
-- Inside psql prompt
CREATE DATABASE plasmagen_2026;

-- Verify creation
\l

-- Exit psql
\q
```

---

## 🐍 Step 2: Setup FastAPI Backend

### 2.1 Navigate to Backend Directory

```bash
cd health_prediction_backend
```

### 2.2 Create Virtual Environment

```bash
# Windows
python -m venv venv
venv\Scripts\activate

# macOS / Linux
python3 -m venv venv
source venv/bin/activate
```

### 2.3 Install Dependencies

```bash
pip install -r requirements.txt
```

This will install:
- FastAPI
- Uvicorn (ASGI server)
- SQLAlchemy (ORM)
- psycopg2 (PostgreSQL driver)
- Pydantic (data validation)
- python-dotenv (environment variables)

### 2.4 Configure Database Connection

**Edit `database.py`:**

Replace `YOUR_PASSWORD` with your PostgreSQL password:

```python
DATABASE_URL = "postgresql://postgres:YOUR_PASSWORD@localhost:5432/plasmagen_2026"
```

**Example:**
```python
DATABASE_URL = "postgresql://postgres:mypassword@localhost:5432/plasmagen_2026"
```

### 2.5 Run the FastAPI Backend

```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

**Output should show:**
```
INFO:     Uvicorn running on http://0.0.0.0:8000 (Press CTRL+C to quit)
INFO:     Started server process [12345]
```

### 2.6 Verify Backend is Running

Open in browser: http://localhost:8000/

You should see:
```json
{
  "message": "Health Prediction API is running",
  "status": "ok",
  "docs": "/docs"
}
```

### 2.7 Check API Documentation (Optional)

Open: http://localhost:8000/docs

This shows the interactive Swagger UI with all API endpoints.

---

## 📱 Step 3: Setup Flutter Frontend

### 3.1 Navigate to Flutter App Directory

```bash
cd health_prediction_app
```

### 3.2 Get Dependencies

```bash
flutter pub get
```

This downloads all required packages from `pubspec.yaml`.

### 3.3 Enable Platform (Web/Android/iOS)

**For Windows/Web:**
```bash
flutter config --enable-windows-desktop
```

**For Android:**
- Connect an Android device or start an Android emulator
- Check: `flutter devices`

**For iOS:**
```bash
flutter config --enable-ios
```

### 3.4 Run the Flutter App

**Web:**
```bash
flutter run -d chrome
```

**Android:**
```bash
flutter run -d android
# or with specific device
flutter run -d <device_id>
```

**iOS:**
```bash
flutter run -d ios
```

**Windows:**
```bash
flutter run -d windows
```

---

## ✅ Step 4: Test the Application

### 4.1 Verify Backend Connection

The Flutter app shows a connection status in the AppBar:
- **"Connected"** (green) = Backend is accessible
- **"Disconnected"** (red) = Backend is not running

### 4.2 Test Patient Operations

1. **Add a Patient:**
   - Click the **+** button
   - Fill in all fields:
     - Full Name: John Doe
     - DOB: 1990-05-15
     - Email: john@example.com
     - Glucose: 125
     - Haemoglobin: 13.5
     - Cholesterol: 195
   - Click "Add Patient"
   - Should show "Patient created successfully"

2. **View Prediction:**
   - The patient card displays health prediction remarks
   - Example: "Healthy", "Risk of Diabetes", "High Cholesterol Risk", "Low Hemoglobin"

3. **Edit Patient:**
   - Click the "Edit" button on a patient card
   - Modify values
   - Click "Update Patient"

4. **Delete Patient:**
   - Click the "Delete" button
   - Confirm deletion in dialog

### 4.3 Verify Database

Check PostgreSQL to confirm data is saved:

```bash
psql -U postgres -d plasmagen_2026

-- Inside psql
\dt  -- Show tables
SELECT * FROM patients;  -- View all patients
\q   -- Exit
```

---

## 🎯 Health Prediction Rules

The AI prediction function in `main.py` follows these rules:

| Condition | Prediction |
|-----------|-----------|
| Glucose > 140 | Risk of Diabetes |
| Cholesterol > 200 | High Cholesterol Risk |
| Haemoglobin < 12 | Low Hemoglobin |
| All normal | Healthy |

**Test Examples:**

1. **Glucose: 160, Haemoglobin: 13, Cholesterol: 190**
   - Prediction: "Risk of Diabetes" ✅

2. **Glucose: 120, Haemoglobin: 10, Cholesterol: 195**
   - Prediction: "Low Hemoglobin" ✅

3. **Glucose: 100, Haemoglobin: 13, Cholesterol: 210**
   - Prediction: "High Cholesterol Risk" ✅

4. **Glucose: 110, Haemoglobin: 13, Cholesterol: 180**
   - Prediction: "Healthy" ✅

---

## 🐛 Troubleshooting

### Issue 1: "Backend Not Connected"

**Solution:**
1. Ensure FastAPI backend is running: `uvicorn main:app --reload`
2. Check if running on correct port: `http://localhost:8000`
3. Check firewall settings
4. Verify base URL in `lib/services/api_service.dart` is correct

### Issue 2: "Database Connection Error"

**Solution:**
1. Verify PostgreSQL is running
2. Check password in `database.py`
3. Ensure `plasmagen_2026` database exists
4. Test connection: `psql -U postgres -d plasmagen_2026`

### Issue 3: "Email Already Exists"

**Solution:**
- Use a unique email address for each patient
- Delete previous patient if reusing email

### Issue 4: "Invalid Date"

**Solution:**
- Date of birth cannot be in the future
- Use valid date format: YYYY-MM-DD
- Example: 1990-05-15 ✅

### Issue 5: "Validation Error"

**Solution:**
- Ensure all numeric fields are positive numbers
- Email must be in valid format (e.g., user@domain.com)
- Full name must not be empty

---

## 📁 Project Structure

```
health_prediction/
├── health_prediction_backend/
│   ├── main.py                 # FastAPI app & endpoints
│   ├── models.py               # SQLAlchemy ORM models
│   ├── database.py             # Database connection
│   ├── schemas.py              # Pydantic schemas
│   ├── requirements.txt         # Python dependencies
│   └── README.md               # Backend setup instructions
│
└── health_prediction_app/
    ├── pubspec.yaml            # Flutter dependencies
    ├── lib/
    │   ├── main.dart           # App entry point
    │   ├── models/
    │   │   └── patient_model.dart     # Patient data model
    │   ├── services/
    │   │   └── api_service.dart       # API client
    │   ├── screens/
    │   │   ├── patient_list_screen.dart      # Main list screen
    │   │   └── add_edit_patient_screen.dart  # Form screen
    │   └── widgets/
    │       └── patient_card.dart      # Patient UI component
    └── README.md               # Frontend setup instructions
```

---

## 🚀 Quick Start Commands

### Terminal 1: Start Backend
```bash
cd health_prediction_backend
python -m venv venv

# Windows
venv\Scripts\activate

# macOS/Linux
source venv/bin/activate

pip install -r requirements.txt
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

### Terminal 2: Start Flutter App
```bash
cd health_prediction_app
flutter pub get
flutter run -d chrome  # or your platform
```

---

## 📚 API Reference

### Base URL
```
http://localhost:8000
```

### Endpoints

#### 1. Create Patient
```http
POST /patients
Content-Type: application/json

{
  "full_name": "John Doe",
  "date_of_birth": "1990-05-15",
  "email": "john@example.com",
  "glucose": 120,
  "haemoglobin": 13.5,
  "cholesterol": 195
}
```

#### 2. Get All Patients
```http
GET /patients
```

#### 3. Get Patient by ID
```http
GET /patients/1
```

#### 4. Update Patient
```http
PUT /patients/1
Content-Type: application/json

{
  "full_name": "John Updated",
  "glucose": 130
}
```

#### 5. Delete Patient
```http
DELETE /patients/1
```

#### 6. Get Prediction
```http
GET /patients/1/predict
```

---

## 🔐 Security Notes

⚠️ **Important:** This setup is for development only.

For production:
1. Use environment variables for database password
2. Implement authentication/authorization
3. Use HTTPS instead of HTTP
4. Restrict CORS origins
5. Add rate limiting
6. Validate all inputs
7. Use secrets management

---

## 📝 Key Features Implemented

✅ **Backend:**
- RESTful CRUD API
- SQLAlchemy ORM with PostgreSQL
- Pydantic data validation
- AI/ML health prediction logic
- CORS enabled
- Automatic table creation
- Comprehensive error handling

✅ **Frontend:**
- Material Design UI
- Patient list with filtering
- Add/Edit/Delete functionality
- Form validation
- Date picker
- Real-time health prediction display
- Connection status indicator
- Pull-to-refresh
- Responsive layout

✅ **Database:**
- PostgreSQL integration
- Patient table with 8 fields
- Automatic schema creation
- Email uniqueness constraint

---

## 📞 Support

For issues or questions:
1. Check the Troubleshooting section above
2. Review API Documentation: http://localhost:8000/docs
3. Check console logs in VS Code terminal
4. Verify all services are running

---

## ✨ Next Steps

After setup, you can:
1. **Deploy Backend:** Use Heroku, AWS, Google Cloud, etc.
2. **Deploy Frontend:** Use Play Store, App Store, or web hosting
3. **Enhance Predictions:** Add more health metrics and ML models
4. **Add Authentication:** Implement user login
5. **Add Analytics:** Track health trends
6. **Add Notifications:** Push health alerts

---

**Happy coding! 🎉**
