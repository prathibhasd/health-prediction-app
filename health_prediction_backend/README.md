# FastAPI Backend - Quick Reference

## 🚀 Quick Start

```bash
# 1. Navigate to backend directory
cd health_prediction_backend

# 2. Create & activate virtual environment
python -m venv venv
venv\Scripts\activate  # Windows
source venv/bin/activate  # macOS/Linux

# 3. Install dependencies
pip install -r requirements.txt

# 4. Configure database password in database.py
# Edit: DATABASE_URL = "postgresql://postgres:YOUR_PASSWORD@localhost:5432/plasmagen_2026"

# 5. Run server
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

## 📍 Server Running

Access at: **http://localhost:8000**

- **API Docs:** http://localhost:8000/docs
- **Health Check:** http://localhost:8000/

---

## 🔌 API Endpoints

### 1️⃣ Health Check
```http
GET /
Response: { "message": "Health Prediction API is running", "status": "ok" }
```

### 2️⃣ Create Patient
```http
POST /patients
Content-Type: application/json

Request Body:
{
  "full_name": "John Doe",
  "date_of_birth": "1990-05-15",
  "email": "john@example.com",
  "glucose": 120,
  "haemoglobin": 13.5,
  "cholesterol": 195
}

Response (201 Created):
{
  "id": 1,
  "full_name": "John Doe",
  "date_of_birth": "1990-05-15",
  "email": "john@example.com",
  "glucose": 120,
  "haemoglobin": 13.5,
  "cholesterol": 195,
  "remarks": "Healthy"
}
```

### 3️⃣ Get All Patients
```http
GET /patients

Response (200 OK):
[
  {
    "id": 1,
    "full_name": "John Doe",
    "date_of_birth": "1990-05-15",
    "email": "john@example.com",
    "glucose": 120,
    "haemoglobin": 13.5,
    "cholesterol": 195,
    "remarks": "Healthy"
  }
]
```

### 4️⃣ Get Single Patient
```http
GET /patients/{id}

Response (200 OK):
{
  "id": 1,
  "full_name": "John Doe",
  "date_of_birth": "1990-05-15",
  "email": "john@example.com",
  "glucose": 120,
  "haemoglobin": 13.5,
  "cholesterol": 195,
  "remarks": "Healthy"
}

Error (404 Not Found):
{ "detail": "Patient with ID 999 not found" }
```

### 5️⃣ Update Patient
```http
PUT /patients/{id}
Content-Type: application/json

Request Body (only update specific fields):
{
  "glucose": 130,
  "cholesterol": 210
}

Response (200 OK):
{
  "id": 1,
  "full_name": "John Doe",
  "date_of_birth": "1990-05-15",
  "email": "john@example.com",
  "glucose": 130,
  "haemoglobin": 13.5,
  "cholesterol": 210,
  "remarks": "High Cholesterol Risk"
}
```

### 6️⃣ Delete Patient
```http
DELETE /patients/{id}

Response (204 No Content):
[empty body]

Error (404 Not Found):
{ "detail": "Patient with ID 999 not found" }
```

### 7️⃣ Get Health Prediction
```http
GET /patients/{id}/predict

Response (200 OK):
{
  "patient_id": 1,
  "full_name": "John Doe",
  "glucose": 120,
  "haemoglobin": 13.5,
  "cholesterol": 195,
  "prediction": "Healthy"
}
```

---

## ✅ Validation Rules

### Full Name
- Required ✓
- String, max 255 characters
- Cannot be empty

### Date of Birth
- Required ✓
- Format: YYYY-MM-DD
- Cannot be in the future
- Example: 1990-05-15 ✓

### Email
- Required ✓
- Must be valid email format
- Must be unique (no duplicates)
- Example: john@example.com ✓

### Glucose
- Required ✓
- Must be positive number (> 0)
- Example: 120.5 ✓

### Haemoglobin
- Required ✓
- Must be positive number (> 0)
- Example: 13.5 ✓

### Cholesterol
- Required ✓
- Must be positive number (> 0)
- Example: 195.0 ✓

---

## 🧠 Health Prediction Logic

The prediction is automatically calculated when:
1. Patient is created
2. Health metrics (glucose, haemoglobin, cholesterol) are updated

### Prediction Rules

| Condition | Result | Color |
|-----------|--------|-------|
| Glucose > 140 | Risk of Diabetes | Orange ⚠️ |
| Cholesterol > 200 | High Cholesterol Risk | Orange ⚠️ |
| Haemoglobin < 12 | Low Hemoglobin | Red 🔴 |
| All normal | Healthy | Green ✅ |

### Test Cases

```
Test 1: Glucose 160, Haemoglobin 13, Cholesterol 190
→ "Risk of Diabetes"

Test 2: Glucose 120, Haemoglobin 10, Cholesterol 195
→ "Low Hemoglobin"

Test 3: Glucose 100, Haemoglobin 13, Cholesterol 210
→ "High Cholesterol Risk"

Test 4: Glucose 110, Haemoglobin 13, Cholesterol 180
→ "Healthy"
```

---

## 🗄️ Database Schema

### Patients Table

```sql
CREATE TABLE patients (
  id SERIAL PRIMARY KEY,
  full_name VARCHAR(255) NOT NULL,
  date_of_birth DATE NOT NULL,
  email VARCHAR(255) UNIQUE NOT NULL,
  glucose FLOAT NOT NULL,
  haemoglobin FLOAT NOT NULL,
  cholesterol FLOAT NOT NULL,
  remarks VARCHAR(255)
);
```

### Sample Queries

```sql
-- View all patients
SELECT * FROM patients;

-- View specific patient
SELECT * FROM patients WHERE id = 1;

-- View patients with diabetes risk
SELECT * FROM patients WHERE remarks = 'Risk of Diabetes';

-- Count patients
SELECT COUNT(*) FROM patients;

-- Delete test data
DELETE FROM patients WHERE email LIKE '%test%';
```

---

## 🔧 Environment Configuration

### Database Connection String
```python
DATABASE_URL = "postgresql://[user]:[password]@[host]:[port]/[database]"
```

### Example Configurations

```python
# Local Development
DATABASE_URL = "postgresql://postgres:mypassword@localhost:5432/plasmagen_2026"

# Docker Container
DATABASE_URL = "postgresql://postgres:mypassword@db:5432/plasmagen_2026"

# Remote Server
DATABASE_URL = "postgresql://user:pass@remote-server.com:5432/plasmagen_2026"
```

---

## 🧪 Testing with cURL

### Create Patient
```bash
curl -X POST http://localhost:8000/patients \
  -H "Content-Type: application/json" \
  -d '{
    "full_name": "Jane Doe",
    "date_of_birth": "1992-03-20",
    "email": "jane@example.com",
    "glucose": 115,
    "haemoglobin": 14,
    "cholesterol": 185
  }'
```

### Get All Patients
```bash
curl http://localhost:8000/patients
```

### Get Patient by ID
```bash
curl http://localhost:8000/patients/1
```

### Update Patient
```bash
curl -X PUT http://localhost:8000/patients/1 \
  -H "Content-Type: application/json" \
  -d '{
    "glucose": 135
  }'
```

### Delete Patient
```bash
curl -X DELETE http://localhost:8000/patients/1
```

---

## 📊 Error Handling

### Common Status Codes

| Code | Meaning | Example |
|------|---------|---------|
| 200 | OK (Success) | GET request successful |
| 201 | Created | Patient created successfully |
| 204 | No Content | Delete successful |
| 400 | Bad Request | Validation error, email exists |
| 404 | Not Found | Patient ID doesn't exist |
| 500 | Server Error | Database connection error |

### Error Response Format

```json
{
  "detail": "Email already exists"
}
```

---

## 📁 Project Files

```
health_prediction_backend/
├── main.py              # FastAPI app & routes
├── models.py            # SQLAlchemy Patient model
├── database.py          # Database connection
├── schemas.py           # Pydantic validation schemas
├── requirements.txt     # Python dependencies
└── venv/                # Virtual environment
```

---

## 🚀 Deployment

### Heroku
```bash
# Add Procfile
web: uvicorn main:app --host 0.0.0.0 --port $PORT

# Deploy
git push heroku main
```

### Docker
```dockerfile
FROM python:3.11
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY . .
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
```

---

## 💡 Tips & Best Practices

✅ Always validate input data
✅ Use appropriate HTTP methods (GET, POST, PUT, DELETE)
✅ Return meaningful error messages
✅ Use HTTPS in production
✅ Implement authentication
✅ Add logging for debugging
✅ Test with API documentation (/docs)
✅ Keep database password secure

---

**Need help?** Check the full setup guide: `HEALTH_PREDICTION_SETUP_GUIDE.md`
