# Lodging & Boarding Assignment Feature

## Overview

This feature allows **Company Admins** (roles 1, 2) to create and manage lodging & boarding assignments for employees attending company events or meetings. Employees can view their assigned accommodations and travel arrangements.

### Key Features

- **Admin Dashboard**: Create, edit, delete, and list all lodging assignments
- **Employee View**: Filter and view personal assignments (assigned, confirmed, completed, cancelled)
- **Detailed Tracking**: Track lodging, boarding, travel arrangements and notes
- **Status Management**: Multiple status options (assigned, confirmed, completed, cancelled)
- **Employee Search**: Quick employee selection from dropdown list

---

## Database Schema

### Table: `lodging_boarding_assignments`

```sql
CREATE TABLE lodging_boarding_assignments (
  id SERIAL PRIMARY KEY,
  user_id INT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  assigned_by_user_id INT NOT NULL REFERENCES users(id),
  event_name VARCHAR(255) NOT NULL,
  event_date DATE NOT NULL,
  location VARCHAR(255) NOT NULL,
  lodging_arrangement VARCHAR(255),
  lodging_details JSONB,
  boarding_arrangement VARCHAR(255),
  boarding_details JSONB,
  travel_arrangement VARCHAR(255),
  travel_details JSONB,
  status VARCHAR(50) CHECK (status IN ('assigned', 'confirmed', 'completed', 'cancelled')),
  notes TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP
);
```

### Migration File: `035_lodging_boarding_assignments.sql`

Located in `/backend/migrations/035_lodging_boarding_assignments.sql`

---

## Backend Implementation

### Route File: `lodgingBoarding.js`

Located in `/backend/src/routes/lodgingBoarding.js`

#### Endpoints

| Method | Endpoint | Description | Auth | Roles |
|--------|----------|-------------|------|-------|
| GET | `/api/lodging-boarding` | List assignments (pagination) | ✅ | 1,2,* |
| GET | `/api/lodging-boarding/users` | Get employee dropdown | ✅ | 1,2 |
| GET | `/api/lodging-boarding/:id` | Get assignment details | ✅ | 1,2,* |
| POST | `/api/lodging-boarding` | Create assignment | ✅ | 1,2 |
| PATCH | `/api/lodging-boarding/:id` | Update assignment | ✅ | 1,2 |
| DELETE | `/api/lodging-boarding/:id` | Delete assignment | ✅ | 1,2 |

#### Request/Response Examples

**POST /api/lodging-boarding**

```json
{
  "userId": 6,
  "eventName": "Annual Meeting 2026",
  "eventDate": "2026-04-15",
  "location": "Mumbai",
  "lodgingArrangement": "Hotel Taj Mahal",
  "lodgingDetails": {
    "hotel": "Taj Mahal Palace",
    "checkIn": "2026-04-15",
    "checkOut": "2026-04-17",
    "roomType": "Deluxe Double",
    "cost": "12000"
  },
  "boardingArrangement": "Hotel buffet meals",
  "boardingDetails": {
    "breakfastTime": "07:00-10:00",
    "lunchTime": "12:30-14:00",
    "dinnerTime": "19:00-22:00"
  },
  "travelArrangement": "Flight + Car",
  "travelDetails": {
    "flight": "AI-501",
    "departureTime": "10:00",
    "carPickup": "Hotel entrance"
  },
  "status": "assigned",
  "notes": "Standard business rates applied"
}
```

**GET /api/lodging-boarding (Response)**

```json
{
  "success": true,
  "data": {
    "assignments": [
      {
        "id": 1,
        "userId": 6,
        "userName": "John Doe",
        "userEmail": "john@company.com",
        "eventName": "Annual Meeting",
        "eventDate": "2026-04-15",
        "location": "Mumbai",
        "lodgingArrangement": "Hotel Taj Mahal",
        "boardingArrangement": "Hotel meals",
        "status": "assigned",
        "assignedByName": "Admin User",
        "createdAt": "2026-04-07T10:30:00Z",
        "updatedAt": "2026-04-07T10:30:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 10,
      "total": 15,
      "pages": 2
    }
  }
}
```

---

## Flutter Implementation

### Data Models

#### File: `lib/models/lodging_boarding_model.dart`

**LodgingBoardingAssignment**

```dart
class LodgingBoardingAssignment {
  final int id;
  final int userId;
  final int assignedByUserId;
  final String eventName;
  final DateTime eventDate;
  final String location;
  final String? lodgingArrangement;
  final Map<String, dynamic>? lodgingDetails;
  final String? boardingArrangement;
  final Map<String, dynamic>? boardingDetails;
  final String? travelArrangement;
  final Map<String, dynamic>? travelDetails;
  final String status; // assigned, confirmed, completed, cancelled
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? userName;
  final String? userEmail;
  final String? assignedByName;
}
```

**SimpleUser**

```dart
class SimpleUser {
  final int id;
  final String fullName;
  final String? email;
}
```

### API Service Methods

#### File: `lib/core/network/api_service.dart`

```dart
// Get list of assignments (with pagination & filtering)
Future<Map<String, dynamic>> getLodgingBoarding({
  int? userId,
  String? status,
  int? page,
  int? limit,
}) async { ... }

// Get employee dropdown list
Future<Map<String, dynamic>> getLodgingBoardingUsers({
  String? search,
}) async { ... }

// Get single assignment
Future<Map<String, dynamic>> getLodgingBoardingDetail(int id) async { ... }

// Create assignment
Future<Map<String, dynamic>> createLodgingBoarding(
  Map<String, dynamic> body
) async { ... }

// Update assignment
Future<Map<String, dynamic>> updateLodgingBoarding(
  int id,
  Map<String, dynamic> body
) async { ... }

// Delete assignment
Future<Map<String, dynamic>> deleteLodgingBoarding(int id) async { ... }
```

### UI Pages

#### 1. Admin Page: `lib/pages/admin/lodging_boarding_admin_page.dart`

**Features:**
- List of all employee assignments with pagination
- Filter by status (assigned, confirmed, completed, cancelled)
- Create new assignment
- Edit existing assignment
- Delete assignment
- View full assignment details

**Usage:**

```dart
// Navigate to admin page
Navigator.push(
  context,
  CupertinoPageRoute(
    builder: (_) => const LodgingBoardingAdminPage(),
  ),
);
```

**Widgets:**
- `LodgingBoardingAdminPage`: Main admin management page
- `_AssignmentCard`: Card widget for each assignment
- `_CreateEditDialog`: Modal dialog for creating/editing assignments

---

#### 2. Employee View: `lib/pages/user/lodging_boarding_view_page.dart`

**Features:**
- List of personal assignments
- Filter by status (all, assigned, confirmed, completed, cancelled)
- View detailed information including:
  - Lodging details (hotel, check-in/out, room type)
  - Boarding details (meal times, arrangements)
  - Travel details (transport mode, booking references)
  - Notes from admin
- Assigned by information
- Refresh capability

**Usage:**

```dart
// Navigate to user view
Navigator.push(
  context,
  CupertinoPageRoute(
    builder: (_) => const LodgingBoardingViewPage(),
  ),
);
```

**Widgets:**
- `LodgingBoardingViewPage`: Main view page
- `_AssignmentCard`: Card widget showing summary
- Detail dialog with full information display

---

## Integration Steps

### 1. Backend Setup (Already Complete)

✅ Migration file created and applied: `035_lodging_boarding_assignments.sql`

✅ Route handler created: `backend/src/routes/lodgingBoarding.js`

✅ Route registered in `backend/src/app.js`:

```javascript
app.use('/api/lodging-boarding', require('./routes/lodgingBoarding'));
```

### 2. Flutter Model (Already Complete)

✅ Model file created: `flutter_app/lib/models/lodging_boarding_model.dart`

✅ API methods added to `flutter_app/lib/core/network/api_service.dart`

### 3. Flutter UI Pages (Already Complete)

✅ Admin page: `flutter_app/lib/pages/admin/lodging_boarding_admin_page.dart`

✅ Employee view: `flutter_app/lib/pages/user/lodging_boarding_view_page.dart`

### 4. Navigation Integration (TODO)

Add navigation to the pages in your main app navigation:

**In your dashboard/home page:**

```dart
// For admins (roles 1, 2)
if (userRole == 1 || userRole == 2) {
  CupertinoButton(
    child: const Text('Lodging & Boarding'),
    onPressed: () => Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (_) => const LodgingBoardingAdminPage(),
      ),
    ),
  );
}

// For all employees
CupertinoButton(
  child: const Text('My Lodging & Boarding'),
  onPressed: () => Navigator.push(
    context,
    CupertinoPageRoute(
      builder: (_) => const LodgingBoardingViewPage(),
    ),
  ),
);
```

---

## Workflow

### Admin Workflow

1. **Navigate** to Lodging & Boarding admin page
2. **Click** "New" button to create assignment
3. **Select** employee from dropdown
4. **Fill** event details:
   - Event name
   - Event date (using date picker)
   - Location
5. **Provide** arrangement details:
   - Lodging: Hotel name, check-in/out dates, room type, cost
   - Boarding: Meal type, timing, dietary requirements
   - Travel: Transport mode, booking reference, pickup location
6. **Add** notes if needed
7. **Set** initial status (default: "assigned")
8. **Save** assignment → Sent to employee

**Later:**
- **Edit**: Click "Edit" on card to modify details or status
- **Delete**: Click "Delete" to remove assignment
- **View**: Click card to see full details

### Employee Workflow

1. **Navigate** to "My Lodging & Boarding"
2. **View** list of assignments
3. **Filter** by status if needed (assigned, confirmed, confirmed, completed)
4. **Tap** card to see full details:
   - Lodging information (hotel, timing, cost)
   - Boarding information (meal arrangements)
   - Travel information (flight, pickup)
   - Notes and status
5. **Confirm** receipt of arrangements when ready

---

## Status Lifecycle

```
assigned → confirmed → completed
   ↓
   ├─→ cancelled
```

| Status | Meaning | Who Sets |
|--------|---------|----------|
| **assigned** | Admin has created and assigned to employee | Admin (default) |
| **confirmed** | Employee has confirmed receipt | Admin |
| **completed** | Event completed, arrangements fulfilled | Admin |
| **cancelled** | Assignment cancelled, no longer valid | Admin |

---

## API Query Examples

### Using cURL

**Create Assignment:**
```bash
curl -X POST http://localhost:3000/api/lodging-boarding \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "userId": 6,
    "eventName": "Team Offesite",
    "eventDate": "2026-04-20",
    "location": "Goa",
    "lodgingArrangement": "Radisson Blu",
    "boardingArrangement": "All meals included",
    "status": "assigned"
  }'
```

**List Assignments:**
```bash
curl -X GET "http://localhost:3000/api/lodging-boarding?status=assigned" \
  -H "Authorization: Bearer YOUR_TOKEN"
```

**Get Employee Dropdown:**
```bash
curl -X GET "http://localhost:3000/api/lodging-boarding/users" \
  -H "Authorization: Bearer YOUR_TOKEN"
```

**Update Assignment:**
```bash
curl -X PATCH http://localhost:3000/api/lodging-boarding/1 \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"status": "confirmed"}'
```

**Delete Assignment:**
```bash
curl -X DELETE http://localhost:3000/api/lodging-boarding/1 \
  -H "Authorization: Bearer YOUR_TOKEN"
```

---

## Error Handling

### Common Error Responses

```json
{
  "success": false,
  "error": "Unauthorized - Admin access required"
}
```

```json
{
  "success": false,
  "error": "User not found"
}
```

```json
{
  "success": false,
  "error": "Assignment not found"
}
```

### Frontend Error Handling

Both pages include automatic error handling with user-friendly messages:

```dart
if (res['success'] != true) {
  _showSnackbar(
    res['error']?.toString() ?? 'Failed to perform action',
    isError: true
  );
}
```

---

## Key Implementation Details

### Role-Based Access

| Action | Admin (1,2) | Other Roles |
|--------|------------|-------------|
| View all assignments | ✅ Yes | ❌ No (own only) |
| Create assignment | ✅ Yes | ❌ No |
| Edit assignment | ✅ Yes | ❌ No |
| Delete assignment | ✅ Yes | ❌ No |
| View own assignments | ✅ Yes | ✅ Yes |

### Data Validation

**Frontend:**
- Employee selection required
- Event name required  
- Location required
- Event date validation (not in past)
- Status field required

**Backend:**
- User existence check
- Role verification (admin only for create/edit/delete)
- Status value validation
- Date validation

### JSONB Fields

The `lodgingDetails`, `boardingDetails`, and `travelDetails` fields are stored as JSONB for flexibility:

**lodging_details structure:**
```json
{
  "hotel": "string",
  "checkIn": "YYYY-MM-DD",
  "checkOut": "YYYY-MM-DD",
  "roomType": "string",
  "cost": "string"
}
```

**boarding_details structure:**
```json
{
  "mealType": "string",
  "breakfastTime": "HH:MM",
  "lunchTime": "HH:MM",
  "dinnerTime": "HH:MM",
  "dietaryRequirements": "string"
}
```

**travel_details structure:**
```json
{
  "transportMode": "string",
  "bookingReference": "string",
  "departureTime": "HH:MM",
  "pickupLocation": "string",
  "cost": "string"
}
```

---

## Testing Checklist

- [ ] Admin can create assignment for employee
- [ ] Admin can edit assignment details
- [ ] Admin can change assignment status
- [ ] Admin can delete assignment
- [ ] Employee sees only their own assignments
- [ ] Employee cannot see other employees' assignments
- [ ] Non-admins cannot access admin page
- [ ] Status filter works correctly
- [ ] Pagination works for large lists
- [ ] Refresh pulls latest data
- [ ] Employee dropdown search works
- [ ] Date picker limits to future dates
- [ ] Error messages display correctly

---

## Future Enhancements

1. **Notifications**: Send push notifications when assignment created/updated
2. **Approvals**: Employee approval workflow before confirmation
3. **Reporting**: Export assignments to CSV/PDF
4. **Calendar View**: Show assignments on calendar
5. **Expenses**: Link to expense claims for the event
6. **Automatic Cancellation**: Cancel completed assignments after event date
7. **Reminders**: Timeline-based reminders (7 days, 1 day before event)
8. **Budgeting**: Track total accommodation costs per event

---

## Troubleshooting

### Assignment not appearing for employee

- Verify user role is assigned correctly
- Check if assignment status is not "cancelled"
- Ensure userId in assignment matches employee's user ID

### Admin page not loading

- Verify user has role 1 or 2
- Check API token is valid
- Check `/api/lodging-boarding` endpoint is accessible

### Employee dropdown empty

- Verify employees exist in `users` table
- Check they are not deleted (check `deleted_at` field)
- Verify API call to `/api/lodging-boarding/users` returns data

---

## API Rate Limiting

No specific rate limits applied. Implement if needed based on deployment requirements.

---

## Security Notes

- All endpoints require authentication (Bearer token)
- Admin endpoints (create, edit, delete) require role 1 or 2
- Employee data access is restricted by user ID
- JSONB fields accept any valid JSON - validate on frontend
- Implement additional audit logging if required for compliance

