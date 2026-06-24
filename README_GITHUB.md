# 🏥 Health Prediction Application

A complete full-stack health prediction application with **Flutter** frontend and **FastAPI** backend for analyzing patient health metrics and providing intelligent health predictions.

![Status](https://img.shields.io/badge/status-production%20ready-brightgreen)
![License](https://img.shields.io/badge/license-MIT-blue)
![Flutter](https://img.shields.io/badge/Flutter-3.0%2B-blue?logo=flutter)
![Python](https://img.shields.io/badge/Python-3.13%2B-blue?logo=python)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-12%2B-336791?logo=postgresql)

---

## 📋 Table of Contents

- [Features](#features)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Quick Start](#quick-start)
- [Prerequisites](#prerequisites)
- [Backend Setup](#backend-setup)
- [Frontend Setup](#frontend-setup)
- [API Documentation](#api-documentation)
- [Health Prediction Rules](#health-prediction-rules)
- [Testing](#testing)
- [Deployment](#deployment)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)

---

## ✨ Features

### Backend (FastAPI)
- ✅ RESTful API with 7 CRUD endpoints
- ✅ AI/ML-powered health prediction engine
- ✅ PostgreSQL database with SQLAlchemy ORM
- ✅ Automatic table creation on startup
- ✅ Email validation and health metrics validation
- ✅ Comprehensive error handling
- ✅ Interactive API documentation (Swagger UI)
- ✅ CORS enabled for cross-origin requests

### Frontend (Flutter)
- ✅ Beautiful Material Design UI
- ✅ Patient list management with real-time updates
- ✅ Add/Edit/Delete patient records
- ✅ Form validation with helpful error messages
- ✅ Color-coded health predictions (Green/Orange/Red)
- ✅ Connection status indicator
- ✅ Pull-to-refresh functionality
- ✅ Responsive design for mobile and web
- ✅ Date picker for patient DOB
- ✅ Cross-platform support (Android, iOS, Web)

### Database (PostgreSQL)
- ✅ Automatic schema creation
- ✅ Unique email constraint
- ✅ Health metrics storage
- ✅ Patient records with health predictions

---

## 🛠️ Tech Stack

| Component | Technology | Version |
|-----------|-----------|---------|
| **Frontend** | Flutter | 3.0+ |
| **Frontend Language** | Dart | 3.0+ |
| **Backend** | FastAPI | 0.104.1 |
| **ASGI Server** | Uvicorn | 0.24.0 |
| **ORM** | SQLAlchemy | 2.0.51 |
| **Database** | PostgreSQL | 12+ |
| **Validation** | Pydantic | 2.5+ |
| **HTTP Client** | http package | 1.1.0 |
| **Date Formatting** | intl | 0.19.0 |

---

## 📁 Project Structure

```
health-prediction-app/
├── health_prediction_backend/          # FastAPI backend
│   ├── main.py                        # API endpoints & app initialization
│   ├── models.py                      # SQLAlchemy ORM models
│   ├── schemas.py                     # Pydantic validation schemas
│   ├── database.py                    # Database connection config
│   ├── requirements.txt               # Python dependencies
│   ├── migrations/                    # Database migrations
│   └── uploads/                       # User uploads (git-ignored)
│
├── health_prediction_app/              # Flutter frontend
│   ├── lib/
│   │   ├── main.dart                  # App entry point
│   │   ├── models/
│   │   │   └── patient_model.dart     # Patient data model
│   │   ├── services/
│   │   │   └── api_service.dart       # API client service
│   │   ├── screens/
│   │   │   ├── patient_list_screen.dart     # Patient list view
│   │   │   └── add_edit_patient_screen.dart # Add/Edit patient form
│   │   └── widgets/
│   │       └── patient_card.dart      # Reusable patient card widget
│   ├── pubspec.yaml                   # Flutter dependencies
│   └── assets/                        # App assets (images, fonts, etc)
│
├── database/                          # Database setup scripts
│   ├── setup.sql                      # Initial schema
│   └── migrations/                    # Migration scripts
│
├── docs/                              # Documentation
│   ├── HEALTH_PREDICTION_SETUP_GUIDE.md
│   ├── CONFIGURATION_TROUBLESHOOTING.md
│   ├── PROJECT_SUMMARY.md
│   └── API reference documentation
│
├── .gitignore                         # Git ignore rules (protects credentials)
├── .env.example                       # Environment variables template
└── README.md                          # This file
```

---

## 🚀 Quick Start

### 1️⃣ Prerequisites

```bash
# Check installations
flutter --version      # Should be 3.0+
python --version       # Should be 3.13+
psql --version         # Should be 12+
git --version          # Should be 2.0+
```

### 2️⃣ Clone Repository

```bash
git clone https://github.com/YOUR_USERNAME/health-prediction-app.git
cd health-prediction-app
```

### 3️⃣ Backend Setup (Terminal 1)

```bash
cd health_prediction_backend

# Create virtual environment
python -m venv venv
venv\Scripts\activate    # Windows
# source venv/bin/activate    # macOS/Linux

# Install dependencies
pip install -r requirements.txt --only-binary :all:

# Create .env file with your PostgreSQL credentials
echo DATABASE_URL=postgresql://postgres:YOUR_PASSWORD@localhost:5432/plasmagen_2026 > .env

# Start backend server
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Backend runs on: **http://localhost:8000**
- API Docs: http://localhost:8000/docs
- ReDoc: http://localhost:8000/redoc

### 4️⃣ Frontend Setup (Terminal 2)

```bash
cd health_prediction_app

# Get Flutter packages
flutter pub get

# Run on Chrome
flutter run -d chrome
```

Frontend opens in: **http://localhost:50000** (Chrome)

---

## 🔧 Detailed Setup

### Backend Setup

#### Database Configuration

1. **Create PostgreSQL database:**
```sql
CREATE DATABASE plasmagen_2026 OWNER postgres;
```

2. **Create `.env` file:**
```env
DATABASE_URL=postgresql://postgres:YOUR_PASSWORD@localhost:5432/plasmagen_2026
```

3. **Run backend** - tables auto-create on first run:
```bash
python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

#### Python Dependencies

```bash
# Install with binary wheels (Windows friendly)
pip install -r requirements.txt --only-binary :all:

# Key packages:
# - fastapi==0.104.1
# - uvicorn==0.24.0
# - sqlalchemy>=2.0.30
# - psycopg2-binary==2.9.11
# - pydantic>=2.5.0
# - python-dotenv==1.0.0
# - email-validator==2.1.0
```

### Frontend Setup

#### Flutter Configuration

```bash
# Get dependencies
flutter pub get

# Run on specific device
flutter run -d chrome        # Web browser
flutter run -d emulator      # Android emulator
flutter run -d ios           # iOS simulator

# Build for production
flutter build apk            # Android APK
flutter build ios            # iOS app
flutter build web            # Web app
```

#### Update API Base URL (if needed)

Edit `lib/services/api_service.dart`:
```dart
static const String baseUrl = 'http://YOUR_BACKEND_URL:8000';
```

---

## 📡 API Documentation

### Endpoints

| Method | Endpoint | Purpose |
|--------|----------|---------|
| GET | `/` | Health check |
| POST | `/patients` | Create patient |
| GET | `/patients` | Get all patients |
| GET | `/patients/{id}` | Get single patient |
| PUT | `/patients/{id}` | Update patient |
| DELETE | `/patients/{id}` | Delete patient |
| GET | `/patients/{id}/predict` | Get health prediction |

### Example: Create Patient

**Request:**
```bash
curl -X POST http://localhost:8000/patients \
  -H "Content-Type: application/json" \
  -d '{
    "full_name": "John Doe",
    "date_of_birth": "1990-05-15",
    "email": "john@example.com",
    "glucose": 95.5,
    "haemoglobin": 14.2,
    "cholesterol": 185.0
  }'
```

**Response:**
```json
{
  "id": 1,
  "full_name": "John Doe",
  "date_of_birth": "1990-05-15",
  "email": "john@example.com",
  "glucose": 95.5,
  "haemoglobin": 14.2,
  "cholesterol": 185.0,
  "remarks": "Healthy"
}
```

---

## 🧬 Health Prediction Rules

The AI/ML engine evaluates patient metrics:

| Condition | Prediction | Color |
|-----------|-----------|-------|
| Glucose > 140 | Risk of Diabetes | 🔴 Red |
| Cholesterol > 200 | High Cholesterol Risk | 🟠 Orange |
| Haemoglobin < 12 | Low Haemoglobin | 🔴 Red |
| All normal | Healthy | 🟢 Green |

**Test Cases:**

```
Test 1: Glucose=160, Chol=150, HB=14 → Risk of Diabetes ✓
Test 2: Glucose=95, Chol=210, HB=14 → High Cholesterol Risk ✓
Test 3: Glucose=95, Chol=150, HB=10 → Low Haemoglobin ✓
Test 4: Glucose=95, Chol=150, HB=14 → Healthy ✓
```

---

## ✅ Testing

### Manual Testing Checklist

- [ ] Backend starts without errors
- [ ] Database connection successful
- [ ] Flutter app connects to backend
- [ ] Create new patient
- [ ] Edit existing patient
- [ ] Delete patient record
- [ ] Health prediction displays correctly
- [ ] Validation catches invalid emails
- [ ] Pull-to-refresh works
- [ ] Connection status shows correctly

### API Testing with Postman

1. Import API: `http://localhost:8000/openapi.json`
2. Test each endpoint
3. Verify response formats

---

## 🚢 Deployment

### Deploy Backend (Heroku/Railway)

```bash
# Create Procfile
echo "web: uvicorn main:app --host 0.0.0.0 --port $PORT" > Procfile

# Deploy to Heroku
heroku create your-app-name
git push heroku main
```

### Deploy Frontend (Firebase Hosting)

```bash
# Build web app
flutter build web

# Deploy
firebase deploy --only hosting
```

---

## 🔧 Troubleshooting

### Backend Issues

**Error: "psycopg2-binary installation failed"**
```bash
pip install --only-binary :all: -r requirements.txt
```

**Error: "Module not found"**
```bash
# Run from correct directory
cd health_prediction_backend
python -m uvicorn main:app --reload
```

**Error: "PostgreSQL connection failed"**
- Check `.env` file has correct password
- Verify PostgreSQL is running
- Check database exists

### Frontend Issues

**Error: "Assets directory not found"**
- Already fixed! Updated `pubspec.yaml`

**Error: "Backend not connected"**
- Ensure backend is running on `http://localhost:8000`
- Check firewall settings
- Verify CORS is enabled

**Error: "flutter run fails"**
```bash
flutter clean
flutter pub get
flutter run -v  # verbose mode for debugging
```

---

## 📝 Documentation

Full documentation available in `/docs`:

- **HEALTH_PREDICTION_SETUP_GUIDE.md** - Complete setup instructions
- **CONFIGURATION_TROUBLESHOOTING.md** - Configuration & troubleshooting
- **PROJECT_SUMMARY.md** - Project overview & architecture

---

## 🤝 Contributing

1. Fork the repository
2. Create feature branch: `git checkout -b feature/AmazingFeature`
3. Commit changes: `git commit -m 'Add AmazingFeature'`
4. Push to branch: `git push origin feature/AmazingFeature`
5. Open Pull Request

---

## 📄 License

This project is licensed under the MIT License - see LICENSE file for details.

---

## 👨‍💻 Author

Created with ❤️ as a full-stack health prediction application.

---

## 📞 Support

For issues, questions, or suggestions:
1. Check the documentation in `/docs`
2. Review troubleshooting section
3. Open a GitHub Issue
4. Create a Discussion

---

## 🎯 Future Enhancements

- [ ] User authentication & authorization
- [ ] Advanced AI predictions (ML models)
- [ ] Patient history & trend analysis
- [ ] Multiple health metrics
- [ ] Export reports (PDF/CSV)
- [ ] Real-time notifications
- [ ] Multi-language support
- [ ] Dark theme support
- [ ] Offline mode for Flutter app
- [ ] Push notifications

---

**Made with Flutter & FastAPI** 🚀
