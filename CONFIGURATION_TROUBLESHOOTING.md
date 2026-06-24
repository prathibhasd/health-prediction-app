# Configuration & Troubleshooting Guide

## 🔧 Configuration Steps

### 1. PostgreSQL Database Connection

**File:** `health_prediction_backend/database.py`

Find this line:
```python
DATABASE_URL = "postgresql://postgres:YOUR_PASSWORD@localhost:5432/plasmagen_2026"
```

Replace `YOUR_PASSWORD` with your PostgreSQL password.

**Examples:**

```python
# If PostgreSQL password is "mypassword"
DATABASE_URL = "postgresql://postgres:mypassword@localhost:5432/plasmagen_2026"

# If PostgreSQL password is "postgres" (default)
DATABASE_URL = "postgresql://postgres:postgres@localhost:5432/plasmagen_2026"

# If PostgreSQL password is "admin123"
DATABASE_URL = "postgresql://postgres:admin123@localhost:5432/plasmagen_2026"
```

**Verify Connection:**
```bash
psql -U postgres -d plasmagen_2026
```

### 2. Flutter Backend URL

**File:** `health_prediction_app/lib/services/api_service.dart`

The base URL is set to:
```dart
static const String baseUrl = 'http://localhost:8000';
```

**Change if backend is on different machine:**
```dart
// For remote server
static const String baseUrl = 'http://192.168.1.100:8000';
// or
static const String baseUrl = 'http://api.example.com';
```

### 3. FastAPI CORS Configuration

**File:** `health_prediction_backend/main.py`

Currently allows all origins (development):
```python
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allow all
)
```

**For production (restrict to specific frontend):**
```python
app.add_middleware(
    CORSMiddleware,
    allow_origins=["https://yourdomain.com"],  # Specific origin
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
```

---

## 🐛 Troubleshooting Guide

### ❌ Backend Connection Issues

#### Problem: "Backend Not Connected" in Flutter app

**Solution Steps:**

1. **Check if FastAPI is running:**
   ```bash
   # Terminal should show:
   # INFO:     Uvicorn running on http://0.0.0.0:8000
   ```

2. **Test with browser:**
   ```
   Open: http://localhost:8000/
   Should show JSON response
   ```

3. **Check firewall:**
   - Windows: Allow Python in Windows Defender Firewall
   - macOS: System Preferences → Security & Privacy → Firewall Options
   - Linux: `sudo ufw allow 8000`

4. **Verify port 8000 is free:**
   ```bash
   # Windows (PowerShell)
   netstat -ano | findstr :8000
   
   # macOS/Linux
   lsof -i :8000
   ```

5. **Restart backend:**
   ```bash
   # Stop: Ctrl+C
   # Start again:
   uvicorn main:app --reload --host 0.0.0.0 --port 8000
   ```

---

### ❌ Database Connection Errors

#### Problem: "psycopg2.OperationalError: FATAL: password authentication failed"

**Solution:**
1. Check password in `database.py`
2. Verify PostgreSQL is running:
   ```bash
   psql -U postgres
   # If prompted for password, it's running
   ```
3. Test connection string:
   ```bash
   psql -U postgres -d plasmagen_2026
   ```
4. If error, reset password:
   ```sql
   ALTER USER postgres WITH PASSWORD 'newpassword';
   ```

#### Problem: "database \"plasmagen_2026\" does not exist"

**Solution:**
```bash
# Connect to PostgreSQL
psql -U postgres

# Inside psql, create database
CREATE DATABASE plasmagen_2026;

# Verify
\l

# Exit
\q
```

#### Problem: "could not translate host name \"localhost\" to address: nodename nor servname provided"

**Solution:**
1. PostgreSQL is not running - start it
2. Try using IP instead:
   ```python
   # In database.py, change localhost to 127.0.0.1
   DATABASE_URL = "postgresql://postgres:password@127.0.0.1:5432/plasmagen_2026"
   ```

---

### ❌ FastAPI Startup Issues

#### Problem: "ModuleNotFoundError: No module named 'fastapi'"

**Solution:**
1. Activate virtual environment:
   ```bash
   # Windows
   venv\Scripts\activate
   
   # macOS/Linux
   source venv/bin/activate
   ```

2. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```

#### Problem: "Address already in use" (Port 8000)

**Solution:**
```bash
# Kill process using port 8000
# Windows (PowerShell)
Stop-Process -Id (Get-NetTCPConnection -LocalPort 8000).OwningProcess -Force

# macOS/Linux
lsof -ti :8000 | xargs kill -9
```

---

### ❌ Flutter App Issues

#### Problem: "Package 'http' is not installed"

**Solution:**
```bash
cd health_prediction_app
flutter pub get
```

#### Problem: "No devices found" when running app

**Solution:**

**For Web:**
```bash
flutter run -d chrome
```

**For Android:**
1. Connect device or start emulator
2. Check devices:
   ```bash
   flutter devices
   ```
3. Run:
   ```bash
   flutter run
   ```

**For iOS:**
```bash
flutter run -d ios
```

#### Problem: "Build failed" when running Flutter

**Solution:**
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run -d chrome
```

---

### ❌ Validation Issues

#### Problem: "Email already exists"

**Solution:**
1. Use unique email for each patient
2. Or delete existing patient:
   ```bash
   psql -U postgres -d plasmagen_2026
   DELETE FROM patients WHERE email = 'duplicate@email.com';
   ```

#### Problem: "Date of birth cannot be in the future"

**Solution:**
- Use date picker (tap date field in app)
- Select date from past
- Cannot use future dates

#### Problem: "Must be a valid email"

**Solution:**
- Use proper email format: `user@domain.com`
- Examples:
  - ✅ john@example.com
  - ✅ user.name+tag@example.co.uk
  - ❌ john@invalid
  - ❌ @example.com
  - ❌ john

#### Problem: "Must be positive number"

**Solution:**
- Enter positive numbers only
- Glucose: 70-200 (typical range)
- Haemoglobin: 10-17 (typical range)
- Cholesterol: 150-300 (typical range)

---

### ❌ Network Issues

#### Problem: "Failed to connect to localhost"

**Solution:**
1. Ensure backend URL is correct:
   ```dart
   // Check in api_service.dart
   static const String baseUrl = 'http://localhost:8000';
   ```

2. For remote backend, use IP/hostname:
   ```dart
   // Example for different machine
   static const String baseUrl = 'http://192.168.1.10:8000';
   ```

3. Verify backend is accessible:
   ```bash
   # From Flutter machine
   curl http://localhost:8000/
   ```

#### Problem: "Connection timeout"

**Solution:**
1. Check if backend is responding slowly
2. Increase timeout in `api_service.dart`:
   ```dart
   final response = await http.get(
     Uri.parse('$baseUrl/patients'),
   ).timeout(const Duration(seconds: 10));  // Increase from 5 to 10
   ```

---

## ✅ Verification Checklist

### Backend Setup
- [ ] Python 3.8+ installed
- [ ] Virtual environment created and activated
- [ ] Dependencies installed: `pip install -r requirements.txt`
- [ ] PostgreSQL running
- [ ] Database `plasmagen_2026` created
- [ ] `database.py` updated with correct password
- [ ] Backend running: `uvicorn main:app --reload`
- [ ] Health check works: http://localhost:8000/ ✓

### Database Setup
- [ ] PostgreSQL running
- [ ] Can connect: `psql -U postgres`
- [ ] Database exists: `plasmagen_2026`
- [ ] Can connect to DB: `psql -U postgres -d plasmagen_2026`

### Flutter Setup
- [ ] Flutter SDK installed
- [ ] Dependencies installed: `flutter pub get`
- [ ] Can run: `flutter run -d chrome`
- [ ] Backend URL correct in `api_service.dart`

### Full System Test
- [ ] Backend running on http://localhost:8000
- [ ] Flutter app running
- [ ] Can see "Connected" in app AppBar
- [ ] Can add a patient
- [ ] Patient appears in list
- [ ] Patient shows in database

---

## 📊 Debugging Tips

### Enable Verbose Logging

**Backend (FastAPI):**
```python
# In main.py, set echo=True in engine
engine = create_engine(DATABASE_URL, echo=True)  # See SQL queries
```

**Flutter:**
```dart
// API calls already have print statements
// Check VS Code terminal or `flutter logs`
```

### Check Database Tables

```bash
# Connect to database
psql -U postgres -d plasmagen_2026

# List tables
\dt

# View patients table structure
\d patients

# View all patients
SELECT * FROM patients;

# Exit
\q
```

### Monitor API Requests

**Check API Documentation:**
```
http://localhost:8000/docs
```

**Test endpoints manually:**
```bash
# Create patient
curl -X POST http://localhost:8000/patients \
  -H "Content-Type: application/json" \
  -d '{"full_name": "Test", "date_of_birth": "1990-01-01", "email": "test@example.com", "glucose": 100, "haemoglobin": 13, "cholesterol": 190}'

# Get all patients
curl http://localhost:8000/patients
```

---

## 🚀 Performance Optimization

### For Large Datasets

**Backend pagination (optional enhancement):**
```python
@app.get("/patients")
def get_all_patients(skip: int = 0, limit: int = 10, db: Session = Depends(get_db)):
    return db.query(Patient).offset(skip).limit(limit).all()
```

**Frontend:**
```dart
// Flutter handles ListView efficiently with scroll
```

### Database Indexing

Already optimized with:
- Primary key on `id`
- Index on `email` (unique)
- Index on `full_name`

---

## 📝 Common Questions

**Q: Can I use a different database?**
A: Yes, change `DATABASE_URL` in `database.py` to any SQLAlchemy-compatible database (MySQL, SQLite, etc.)

**Q: Can I deploy to cloud?**
A: Yes, use Heroku, AWS, Google Cloud, etc. Update `DATABASE_URL` and Flask host settings.

**Q: Can I add more fields?**
A: Yes, add to `Patient` model and create database migration.

**Q: How to reset database?**
A: 
```sql
DROP TABLE patients;
-- Then restart backend to recreate table
```

**Q: How to backup data?**
A:
```bash
pg_dump -U postgres plasmagen_2026 > backup.sql
```

---

## 🆘 Still Having Issues?

1. **Read the error message carefully** - it often tells you the problem
2. **Check all three components running:**
   - PostgreSQL ✓
   - FastAPI backend ✓
   - Flutter app ✓
3. **Review setup guide:** `HEALTH_PREDICTION_SETUP_GUIDE.md`
4. **Check API docs:** http://localhost:8000/docs
5. **Test with curl:** `curl http://localhost:8000/patients`
6. **Check database:** `SELECT * FROM patients;`
7. **Review console logs** in VS Code terminal

---

**Good luck! 🚀**
