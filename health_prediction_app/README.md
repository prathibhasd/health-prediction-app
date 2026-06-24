# Health Prediction Flutter App - Quick Reference

## 🚀 Quick Start

```bash
# 1. Navigate to app directory
cd health_prediction_app

# 2. Get dependencies
flutter pub get

# 3. Run the app
flutter run -d chrome     # Web
flutter run -d android    # Android
flutter run -d ios        # iOS
flutter run -d windows    # Windows
```

---

## 📱 App Features

### 🏠 Patient List Screen
- **Display:** All patients in a scrollable list
- **Patient Card Shows:**
  - Patient ID (badge)
  - Full name & email
  - Health metrics (Glucose, Haemoglobin, Cholesterol)
  - Health prediction (colored by risk level)
  - Date of birth
  - Edit & Delete buttons

### ➕ Add Patient Screen
- **Form Fields:**
  - Full Name (text input)
  - Date of Birth (date picker)
  - Email (email validation)
  - Glucose (numeric input)
  - Haemoglobin (numeric input)
  - Cholesterol (numeric input)
- **Validation:**
  - All fields required
  - Email format validation
  - Numeric fields must be positive
  - DOB cannot be in future
- **Actions:**
  - Add Patient button
  - Cancel button

### ✏️ Edit Patient Screen
- Similar to Add Patient
- Pre-filled with current data
- Update Patient button instead of Add
- Cancel button

---

## 🎨 UI Components

### Patient Card Widget
```dart
PatientCard(
  patient: patient,
  onEdit: () { /* Edit logic */ },
  onDelete: () { /* Delete logic */ },
)
```

**Features:**
- Color-coded remarks (green=healthy, orange=warning, red=critical)
- Icons for visual clarity
- Action buttons
- Confirmation dialog on delete

### Health Prediction Colors

| Prediction | Color | Icon |
|-----------|-------|------|
| Healthy | Green ✅ | check_circle |
| Risk of Diabetes | Orange ⚠️ | warning |
| High Cholesterol Risk | Orange ⚠️ | warning |
| Low Hemoglobin | Red 🔴 | error |

---

## 🔌 API Integration

### Base URL
```dart
static const String baseUrl = 'http://localhost:8000';
```

### API Methods

#### Create Patient
```dart
final patient = Patient(
  fullName: 'John Doe',
  dateOfBirth: DateTime(1990, 5, 15),
  email: 'john@example.com',
  glucose: 120,
  haemoglobin: 13.5,
  cholesterol: 195,
);

await ApiService.createPatient(patient);
```

#### Get All Patients
```dart
List<Patient> patients = await ApiService.getAllPatients();
```

#### Get Single Patient
```dart
Patient patient = await ApiService.getPatient(1);
```

#### Update Patient
```dart
Patient updated = await ApiService.updatePatient(1, patient);
```

#### Delete Patient
```dart
await ApiService.deletePatient(1);
```

#### Check Connection
```dart
bool connected = await ApiService.checkConnection();
```

---

## 📁 Project Structure

```
health_prediction_app/
├── pubspec.yaml                          # Dependencies
├── lib/
│   ├── main.dart                         # App entry point
│   ├── models/
│   │   └── patient_model.dart           # Patient class
│   ├── services/
│   │   └── api_service.dart             # API communication
│   ├── screens/
│   │   ├── patient_list_screen.dart     # Main screen
│   │   └── add_edit_patient_screen.dart # Form screen
│   └── widgets/
│       └── patient_card.dart            # Patient card UI
└── test/                                 # Unit tests
```

---

## 📦 Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.1.0              # API requests
  intl: ^0.19.0            # Date formatting
  email_validator: ^2.1.17 # Email validation
```

---

## 🧪 Testing the App

### Test Case 1: Add Healthy Patient
```
Full Name: Alice Johnson
DOB: 1988-09-12
Email: alice@example.com
Glucose: 110
Haemoglobin: 13.5
Cholesterol: 180

Expected: Shows "Healthy" ✅
```

### Test Case 2: Add Patient with Diabetes Risk
```
Full Name: Bob Smith
DOB: 1995-03-20
Email: bob@example.com
Glucose: 160
Haemoglobin: 13
Cholesterol: 190

Expected: Shows "Risk of Diabetes" ⚠️
```

### Test Case 3: Add Patient with Low Hemoglobin
```
Full Name: Carol White
DOB: 1992-11-05
Email: carol@example.com
Glucose: 100
Haemoglobin: 10
Cholesterol: 195

Expected: Shows "Low Hemoglobin" 🔴
```

### Test Case 4: Edit Patient
```
1. Select existing patient
2. Modify glucose value (e.g., 130)
3. Click "Update Patient"
4. Verify changes reflected in list
```

### Test Case 5: Delete Patient
```
1. Click delete button
2. Confirm in dialog
3. Patient removed from list
4. Toast shows "deleted successfully"
```

---

## 🎯 User Flows

### Add New Patient Flow
```
Tap FAB (+)
    ↓
Navigate to Add Screen
    ↓
Fill all form fields
    ↓
Tap "Add Patient"
    ↓
API call to backend
    ↓
Show success message
    ↓
Return to list (refreshed)
```

### Edit Patient Flow
```
Tap "Edit" on patient card
    ↓
Navigate to Edit Screen (pre-filled)
    ↓
Modify fields
    ↓
Tap "Update Patient"
    ↓
API call to backend
    ↓
Show success message
    ↓
Return to list (refreshed)
```

### Delete Patient Flow
```
Tap "Delete" on patient card
    ↓
Show confirmation dialog
    ↓
Confirm deletion
    ↓
API call to backend
    ↓
Show success message
    ↓
Remove from list
```

---

## ⚙️ Configuration

### Change API Base URL
Edit `lib/services/api_service.dart`:

```dart
// Line 7
static const String baseUrl = 'http://localhost:8000';
```

### Change Theme Colors
Edit `lib/main.dart`:

```dart
ThemeData(
  primarySwatch: Colors.blue,  // Change to Colors.red, Colors.green, etc.
)
```

---

## 🐛 Common Issues

### Issue: "Backend Not Connected"
**Solution:**
1. Check if FastAPI backend is running
2. Verify backend is on localhost:8000
3. Check firewall settings
4. Restart the app

### Issue: "Email Already Exists"
**Solution:**
- Use unique email for each patient
- Delete or edit existing patient with same email

### Issue: "Invalid Date Format"
**Solution:**
- DOB cannot be in future
- Use date picker (tap on date field)
- Format: YYYY-MM-DD

### Issue: "Validation Error"
**Solution:**
- Ensure all fields are filled
- Numbers must be positive
- Email must be valid format

### Issue: "App crashes on startup"
**Solution:**
- Run `flutter pub get`
- Clean build: `flutter clean`
- Run: `flutter run -d chrome`

---

## 📊 Data Models

### Patient Model
```dart
Patient(
  id: 1,                                    // Optional (auto-generated)
  fullName: 'John Doe',                    // Required
  dateOfBirth: DateTime(1990, 5, 15),      // Required
  email: 'john@example.com',               // Required
  glucose: 120,                             // Required, > 0
  haemoglobin: 13.5,                       // Required, > 0
  cholesterol: 195,                         // Required, > 0
  remarks: 'Healthy',                      // Auto-calculated
)
```

---

## 🔐 Validation Rules

### Full Name
✓ Required
✓ At least 1 character
✓ Max 255 characters

### Email
✓ Required
✓ Valid email format (user@domain.com)
✓ Unique (no duplicates in database)

### Date of Birth
✓ Required
✓ Cannot be in future
✓ Use date picker for selection

### Glucose
✓ Required
✓ Positive number (> 0)
✓ Decimal allowed

### Haemoglobin
✓ Required
✓ Positive number (> 0)
✓ Decimal allowed

### Cholesterol
✓ Required
✓ Positive number (> 0)
✓ Decimal allowed

---

## 💡 Tips & Best Practices

✅ Always check backend connection first
✅ Use date picker for date input
✅ Validate email before submission
✅ Show loading indicators during API calls
✅ Handle errors gracefully
✅ Display success/error messages
✅ Pull-to-refresh to get latest data
✅ Test all CRUD operations

---

## 🚀 Build & Distribution

### Build APK (Android)
```bash
flutter build apk
# Output: build/app/outputs/flutter-app-release.apk
```

### Build Web
```bash
flutter build web
# Output: build/web/
```

### Build Windows
```bash
flutter build windows
# Output: build/windows/runner/Release/
```

### Build iOS
```bash
flutter build ios
# Open in Xcode to complete
```

---

**Need help?** Check the full setup guide: `../HEALTH_PREDICTION_SETUP_GUIDE.md`
