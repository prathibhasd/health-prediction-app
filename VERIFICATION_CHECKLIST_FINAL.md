# ✅ Verification & Setup Checklist

Use this checklist to verify your Health Prediction Application is properly set up and working.

---

## 🔧 Pre-Setup Verification

### System Requirements

- [ ] Python 3.8+ installed
  ```bash
  python --version  # Should show 3.8 or higher
  ```

- [ ] PostgreSQL 12+ installed
  ```bash
  psql --version  # Should show version info
  ```

- [ ] Flutter SDK installed
  ```bash
  flutter --version  # Should show version info
  ```

- [ ] Dart SDK available
  ```bash
  dart --version  # Should show version info
  ```

---

## 🗄️ Database Setup Verification

- [ ] PostgreSQL service is running
  ```bash
  psql -U postgres  # Should connect successfully
  \q               # Exit
  ```

- [ ] Database `plasmagen_2026` exists
  ```bash
  psql -U postgres -d plasmagen_2026  # Should connect
  \q
  ```

- [ ] `patients` table is accessible
  ```bash
  psql -U postgres -d plasmagen_2026
  \dt              # Should show patients table
  SELECT COUNT(*) FROM patients;  # Should return a number
  \q
  ```

---

## 🐍 Backend Setup Verification

### Directory Setup

- [ ] Backend directory exists: `health_prediction_backend/`
- [ ] Virtual environment created: `venv/` folder exists
- [ ] All required files present:
  - [ ] `main.py`
  - [ ] `models.py`
  - [ ] `database.py`
  - [ ] `schemas.py`
  - [ ] `requirements.txt`

### Configuration

- [ ] `database.py` configured with correct password
  ```python
  # Check this line has YOUR actual password, not "YOUR_PASSWORD"
  DATABASE_URL = "postgresql://postgres:ACTUALPASSWORD@localhost:5432/plasmagen_2026"
  ```

- [ ] Virtual environment activated
  ```bash
  # Windows: venv\Scripts\activate
  # Should show (venv) prefix in terminal
  ```

- [ ] Dependencies installed
  ```bash
  pip list | findstr fastapi  # Should show fastapi
  ```

### Backend Running

- [ ] Backend server started successfully
  ```bash
  uvicorn main:app --reload --host 0.0.0.0 --port 8000
  # Should show: INFO: Uvicorn running on http://0.0.0.0:8000
  ```

- [ ] Health check endpoint works
  ```bash
  # Open browser or terminal in new window:
  curl http://localhost:8000/
  # Should return JSON with "status": "ok"
  ```

- [ ] API documentation accessible
  ```
  http://localhost:8000/docs
  # Should show Swagger UI with all endpoints
  ```

---

## 📱 Flutter Setup Verification

### Directory Setup

- [ ] Frontend directory exists: `health_prediction_app/`
- [ ] All required files present:
  - [ ] `pubspec.yaml`
  - [ ] `lib/main.dart`
  - [ ] `lib/models/patient_model.dart`
  - [ ] `lib/services/api_service.dart`
  - [ ] `lib/screens/patient_list_screen.dart`
  - [ ] `lib/screens/add_edit_patient_screen.dart`
  - [ ] `lib/widgets/patient_card.dart`

### Configuration

- [ ] API base URL correct in `lib/services/api_service.dart`
  ```dart
  static const String baseUrl = 'http://localhost:8000';
  ```

- [ ] Dependencies downloaded
  ```bash
  flutter pub get
  # Should show "Running pub get..." then "Done"
  ```

### Frontend Running

- [ ] Flutter app starts successfully
  ```bash
  flutter run -d chrome
  # Should open app in Chrome/browser
  ```

- [ ] Backend connection shows as "Connected"
  - Look at AppBar (top of screen)
  - Should show green "Connected" badge
  - If red "Disconnected", backend may not be running

---

## 🧪 Full System Integration Test

### Test 1: Add a Patient

Follow these exact steps:

1. [ ] Open Flutter app in browser
2. [ ] Click the **+** (FAB) button
3. [ ] Fill in form with test data:
   ```
   Full Name: Test Patient One
   DOB: 1990-05-15 (use date picker)
   Email: test1@example.com
   Glucose: 110
   Haemoglobin: 13.5
   Cholesterol: 180
   ```
4. [ ] Click "Add Patient" button
5. [ ] See success message: "Patient created successfully"
6. [ ] Get redirected to patient list
7. [ ] New patient appears in list

**Expected Prediction:** "Healthy" ✅

### Test 2: Verify in Database

```bash
psql -U postgres -d plasmagen_2026
SELECT * FROM patients;
# Should show the patient you just added

# Verify specific fields
SELECT full_name, email, glucose, remarks FROM patients WHERE email = 'test1@example.com';
# Should show: Test Patient One | test1@example.com | 110 | Healthy
```

- [ ] Patient data found in database
- [ ] All fields correct
- [ ] Remarks shows "Healthy"

### Test 3: Edit Patient

1. [ ] In Flutter app, find the patient card
2. [ ] Click "Edit" button
3. [ ] Change glucose to 160
4. [ ] Click "Update Patient"
5. [ ] See success message
6. [ ] Patient updated in list
7. [ ] Remarks changed to "Risk of Diabetes" ⚠️

- [ ] Edit operation successful
- [ ] Prediction updated correctly

### Test 4: Delete Patient

1. [ ] Click "Delete" button on patient card
2. [ ] Confirm in dialog
3. [ ] See success message
4. [ ] Patient removed from list

- [ ] Delete operation successful
- [ ] Patient removed from database

### Test 5: Test Different Predictions

Add patients with different metrics to verify predictions:

**Test 5a: Low Hemoglobin**
```
Name: Low Hemoglobin Test
Email: test.lh@example.com
Glucose: 100
Hemoglobin: 10    ← Low
Cholesterol: 190
Expected: "Low Hemoglobin" 🔴
```
- [ ] Shows correct prediction

**Test 5b: High Cholesterol**
```
Name: High Cholesterol Test
Email: test.hc@example.com
Glucose: 100
Hemoglobin: 13.5
Cholesterol: 220  ← High
Expected: "High Cholesterol Risk" ⚠️
```
- [ ] Shows correct prediction

**Test 5c: Multiple Risk Factors**
```
Name: Multiple Risk Test
Email: test.mr@example.com
Glucose: 160      ← High
Hemoglobin: 13
Cholesterol: 180
Expected: "Risk of Diabetes" ⚠️
(Only first risk shown)
```
- [ ] Shows correct prediction

---

## 🔌 API Endpoint Verification

Test each API endpoint using curl or Postman:

### GET /
```bash
curl http://localhost:8000/
```
- [ ] Returns status "ok"

### POST /patients
```bash
curl -X POST http://localhost:8000/patients \
  -H "Content-Type: application/json" \
  -d '{"full_name":"API Test","date_of_birth":"1990-01-01","email":"api@test.com","glucose":120,"haemoglobin":13,"cholesterol":190}'
```
- [ ] Returns 201 Created
- [ ] Patient has remarks field populated

### GET /patients
```bash
curl http://localhost:8000/patients
```
- [ ] Returns array of patients
- [ ] Each patient has all required fields

### GET /patients/{id}
```bash
curl http://localhost:8000/patients/1
```
- [ ] Returns single patient
- [ ] All fields present

### PUT /patients/{id}
```bash
curl -X PUT http://localhost:8000/patients/1 \
  -H "Content-Type: application/json" \
  -d '{"glucose":130}'
```
- [ ] Returns 200 OK
- [ ] Glucose updated
- [ ] Remarks recalculated

### DELETE /patients/{id}
```bash
curl -X DELETE http://localhost:8000/patients/1
```
- [ ] Returns 204 No Content
- [ ] Patient removed from database

---

## 📊 Validation Testing

### Email Validation

- [ ] Valid email accepted:
  ```
  john@example.com ✓
  ```
  
- [ ] Invalid email rejected:
  ```
  john@invalid ✗
  @example.com ✗
  user@localhost ✗
  ```

### Numeric Validation

- [ ] Positive numbers accepted:
  ```
  120, 13.5, 195.0 ✓
  ```
  
- [ ] Negative numbers rejected:
  ```
  -100 ✗
  ```
  
- [ ] Zero rejected:
  ```
  0 ✗
  ```

### Date Validation

- [ ] Past date accepted:
  ```
  1990-05-15 ✓
  ```
  
- [ ] Future date rejected:
  ```
  2099-12-31 ✗
  ```

### Required Fields

- [ ] All fields required
- [ ] Empty form cannot submit
- [ ] Shows validation errors

---

## 🔄 Connection Status Verification

### When Backend is Running

- [ ] AppBar shows green "Connected" badge
- [ ] API calls work
- [ ] Patient list loads

### When Backend is Offline

1. [ ] Stop backend: Press Ctrl+C in backend terminal
2. [ ] Refresh Flutter app or click reload
3. [ ] AppBar shows red "Disconnected" badge
4. [ ] Shows connection error screen
5. [ ] "Retry Connection" button appears
6. [ ] Can restart and reconnect

---

## 📝 Log Verification

### Backend Logs

When you add/update/delete a patient, you should see:

```
INFO: POST /patients
INFO: Starting database session
INFO: Patient created successfully
```

- [ ] Logs show API calls
- [ ] Logs show database operations
- [ ] No error messages

### Flutter Logs

```bash
flutter logs
```

Should show debug prints when:
- [ ] App starts
- [ ] API calls made
- [ ] Data received
- [ ] Navigation happens

---

## 🔐 Security Verification

- [ ] Database password is NOT "YOUR_PASSWORD"
- [ ] Database password is NOT in version control
- [ ] CORS allows all origins (development only)
- [ ] No sensitive data in logs
- [ ] HTTPS not required for development

---

## ⚡ Performance Verification

### API Response Time

- [ ] GET /patients completes in < 1 second
- [ ] POST /patients completes in < 1 second
- [ ] No timeouts

### Database Performance

- [ ] Queries complete quickly
- [ ] No database locks
- [ ] Indexes working (email lookup fast)

### UI Performance

- [ ] Smooth scrolling
- [ ] No lag when updating
- [ ] Animations smooth

---

## 🎯 Final Verification Checklist

### All Systems

- [ ] Backend running and accessible
- [ ] Database created and populated
- [ ] Flutter app running and connected
- [ ] All CRUD operations working
- [ ] Predictions calculating correctly
- [ ] Validation working properly
- [ ] Errors handled gracefully
- [ ] UI responsive and smooth

### Code Quality

- [ ] Backend code has comments
- [ ] Frontend code has comments
- [ ] No console errors
- [ ] No database warnings
- [ ] Clean console output

### Documentation

- [ ] README.md present
- [ ] Setup guide completed
- [ ] This checklist completed
- [ ] Configuration documented

---

## 🚀 Ready to Go!

If all items are checked, your Health Prediction Application is:

✅ **Fully Functional**
✅ **Properly Configured**
✅ **Successfully Tested**
✅ **Ready for Use**

---

## 📞 Troubleshooting Checklist

If something is NOT working:

1. [ ] Read error message carefully
2. [ ] Check appropriate README:
   - Backend issues → `health_prediction_backend/README.md`
   - Frontend issues → `health_prediction_app/README.md`
3. [ ] Consult troubleshooting guide:
   - `CONFIGURATION_TROUBLESHOOTING.md`
4. [ ] Verify all systems running:
   - [ ] PostgreSQL running
   - [ ] FastAPI backend running
   - [ ] Flutter app open
5. [ ] Check database connection:
   ```bash
   psql -U postgres -d plasmagen_2026
   SELECT * FROM patients;
   \q
   ```
6. [ ] Check backend health:
   ```bash
   curl http://localhost:8000/
   ```
7. [ ] Review logs for errors

---

## 📊 Test Data Summary

### Test Patient Records

| Name | Email | Glucose | Hb | Cholesterol | Expected Prediction |
|------|-------|---------|----|-----------|--------------------|
| Alice Healthy | alice@test.com | 110 | 13.5 | 180 | Healthy ✅ |
| Bob Diabetes | bob@test.com | 160 | 13 | 190 | Risk of Diabetes ⚠️ |
| Carol Hemoglobin | carol@test.com | 100 | 10 | 195 | Low Hemoglobin 🔴 |
| David Cholesterol | david@test.com | 100 | 13 | 220 | High Cholesterol ⚠️ |

---

## ✨ Success Criteria

You know your setup is successful when:

1. ✅ Backend starts without errors
2. ✅ Database connects successfully
3. ✅ Flutter app opens and shows "Connected"
4. ✅ Can add patients with auto-generated predictions
5. ✅ Can view, edit, and delete patients
6. ✅ Data persists in database
7. ✅ Predictions are accurate
8. ✅ UI is responsive and smooth
9. ✅ No console errors
10. ✅ All validations working

---

**Congratulations! You have successfully set up the Health Prediction Application! 🎉**

For more details, refer to:
- [README.md](README.md) - Main overview
- [HEALTH_PREDICTION_SETUP_GUIDE.md](HEALTH_PREDICTION_SETUP_GUIDE.md) - Complete setup guide
- [PROJECT_SUMMARY.md](PROJECT_SUMMARY.md) - Project details

**Happy coding! 💻🏥**
