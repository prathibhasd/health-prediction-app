# Expense Submission Deadline Warning Feature

## Overview

This feature displays a countdown warning banner in the Expenses Module when agents navigate to **Dashboard → Expenses** after the 5th of any month. The warning alerts them about the upcoming deadline to submit their monthly expenses before the month closes.

### Key Features

- **Automatic Detection**: Checks if current date is past the 5th of month
- **Deadline Countdown**: Shows exact number of days remaining until end of month
- **Status Display**: Indicates current monthly submission status (pending, submitted, etc.)
- **Smart Styling**: 
  - **Yellow Warning** (orange): 6+ days remaining
  - **Red Alert**: 5 days or less remaining
- **Loads on Entry**: Calculation performed when Expenses Module opens
- **Month Closure Check**: Banner only shows if current month is not yet closed

---

## Implementation Details

### 1. **Data Flow**

```
ExpensesPage._loadInitialData()
    ↓
_loadMonthlySubmissionStatus()
    ↓
ApiService.getExpenseMonthSummary(currentMonth)
    ↓
Backend: /tp-expenses/month-summary
    ↓
Response: {status, isClosed, ...}
    ↓
Calculate: shouldShowWarning, daysUntilDeadline
    ↓
Pass to ExpensesView → ExpensesViewMobile
    ↓
Display: _DeadlineWarningBanner widget
```

### 2. **Logic Flow**

**Calculate Warning Visibility:**
```dart
// Get current date
final now = DateTime.now();

// Show warning if BOTH conditions met:
// 1. Past the 5th of month
// 2. Month is NOT closed
final shouldShow = now.day > 5 && !isClosed;

// Calculate days remaining until end of month
final lastDayOfMonth = DateTime(now.year, now.month + 1, 0);
final daysLeft = lastDayOfMonth.difference(now).inDays;

// Clamp between 0-31 days
final daysUntilDeadline = daysLeft.clamp(0, 31);
```

### 3. **Color Coding**

| Days Left | Status | Color | Icon |
|-----------|--------|-------|------|
| 6+ | Warning | Orange | ℹ️ info_circle_fill |
| ≤5 | Critical | Red | ⚠️ exclamationmark_circle_fill |

---

## Backend Integration

### API Endpoint

**GET** `/tp-expenses/month-summary`

**Parameters:**
```
month: "YYYY-MM" (e.g., "2026-04")
```

**Response Structure:**
```json
{
  "success": true,
  "data": {
    "status": "pending",      // pending, submitted, approved, rejected, etc.
    "isClosed": false,        // whether month is closed for submissions
    "totalExpenses": 5000,    // total expense amount
    "submittedDate": "2026-04-08T14:30:00Z",
    "approvalStatus": "pending"
  }
}
```

---

## Flutter File Changes

### 1. **lib/pages/expenses/expenses_page.dart**

**Added State Variables:**
```dart
// ── Deadline warning banner ───────────────────────────────────────
bool    _shouldShowDeadlineWarning = false;
int     _daysUntilDeadline = 0;
bool    _isMonthClosed = false;
String? _monthlySubmissionStatus; // pending, submitted, approved, etc.
```

**New Method:**
```dart
/// Load the current month's submission status and calculate deadline warning.
Future<void> _loadMonthlySubmissionStatus() async {
  final currentMonth = DateFormat('yyyy-MM').format(DateTime.now());
  final res = await ApiService.getExpenseMonthSummary(currentMonth);
  
  // Calculate warning: show if past 5th and month not closed
  final now = DateTime.now();
  final shouldShow = now.day > 5 && !isClosed;
  final daysLeft = lastDayOfMonth.difference(now).inDays;
  
  setState(() {
    _shouldShowDeadlineWarning = shouldShow;
    _daysUntilDeadline = daysLeft.clamp(0, 31);
    _monthlySubmissionStatus = status;
  });
}
```

**Updated Init:**
```dart
Future<void> _loadInitialData() async {
  await Future.wait([
    _loadCategories(),
    _loadTourPlanModels(),
    _loadTourPlans(),
    _loadMonthlySubmissionStatus(),  // NEW
  ]);
}
```

**Pass to View:**
```dart
return ExpensesView(
  // ... existing parameters ...
  shouldShowDeadlineWarning: _shouldShowDeadlineWarning,
  daysUntilDeadline: _daysUntilDeadline,
  monthlySubmissionStatus: _monthlySubmissionStatus,
);
```

### 2. **lib/views/expenses/expenses_view.dart**

**Added Fields:**
```dart
final bool    shouldShowDeadlineWarning;
final int     daysUntilDeadline;
final String? monthlySubmissionStatus;
```

**Constructor Parameters:**
```dart
required this.shouldShowDeadlineWarning,
required this.daysUntilDeadline,
required this.monthlySubmissionStatus,
```

**Pass to Mobile:**
```dart
return ExpensesViewMobile(
  // ... existing ...
  shouldShowDeadlineWarning: shouldShowDeadlineWarning,
  daysUntilDeadline: daysUntilDeadline,
  monthlySubmissionStatus: monthlySubmissionStatus,
);
```

### 3. **lib/views/expenses/expenses_view_mobile.dart**

**Added Fields & Constructor:**
```dart
final bool    shouldShowDeadlineWarning;
final int     daysUntilDeadline;
final String? monthlySubmissionStatus;
```

**Conditional Banner in SliverList:**
```dart
// ── Deadline Warning Banner ──────────────────────────────────────
if (shouldShowDeadlineWarning)
  SliverToBoxAdapter(
    child: _DeadlineWarningBanner(
      daysUntilDeadline: daysUntilDeadline,
      submissionStatus: monthlySubmissionStatus,
    ),
  ),
```

**New Widget:**
```dart
class _DeadlineWarningBanner extends StatelessWidget {
  final int daysUntilDeadline;
  final String? submissionStatus;

  // Display warning banner with:
  // - Icon (orange info or red alert)
  // - Days countdown
  // - Submission status
  // - Color changes based on urgency
}
```

---

## User Experience

### Scenario 1: April 7th, Not Submitted

```
[⚠️] Submission Deadline Reminder
     Submit your expenses in the next 23 days
     Status: pending
```

### Scenario 2: April 25th, Not Submitted

```
[⚠️] Submission Deadline Reminder
     Submit your expenses in the next 5 days
     Status: pending
```

### Scenario 3: April 29th, Still Not Submitted

```
[🔴] Submission Deadline Reminder
     Submit your expenses in the next 1 day
     Status: pending
```

### Scenario 4: Month Closed or Before 5th

✗ No banner displayed

---

## Timing & Triggers

| Trigger | Condition | Banner Shows |
|---------|-----------|--------------|
| User opens Expenses | Day 1-4 of month | ❌ No |
| User opens Expenses | Day 5 onwards | ✅ Yes (if not closed) |
| User opens Expenses | Next month begins | ❌ No (month closed) |
| User submits expenses | Day 6+ | Status updates, banner stays |
| Admin closes month | Day 1-31 | ❌ No (month closed) |

---

## Testing Checklist

- [ ] Banner appears on April 6th or later
- [ ] Banner does NOT appear before April 5th
- [ ] Banner does NOT appear after month is closed
- [ ] Days countdown is accurate (end of month - today)
- [ ] Background color is orange (6+ days left)
- [ ] Background color is red (≤5 days left)
- [ ] Status displays correctly (pending/submitted/etc.)
- [ ] Banner disappears when navigating away
- [ ] Banner appears again when returning to Expenses
- [ ] Works for different months (May, June, etc.)
- [ ] Works across year boundary (Dec → Jan)

---

## Technical Notes

### Date Calculations

**Days Until Deadline:**
```dart
final lastDayOfMonth = DateTime(now.year, now.month + 1, 0);
final daysLeft = lastDayOfMonth.difference(now).inDays;
final daysUntilDeadline = daysLeft.clamp(0, 31);
```

This ensures:
- On March 31st: 0 days (deadline reached)
- On March 30th: 1 day remaining
- On March 1st: 31 days remaining (clamp prevents negative)

### Performance

- **Calculation**: One-time at module load, cached in state
- **API Call**: Single request to `/tp-expenses/month-summary`
- **Widget Rebuild**: Only if warning state changes
- **Memory**: Minimal (3 integers + 1 string)

### Error Handling

If API fails to load monthly status:
```dart
if (res['success'] != true) {
  // status, isClosed default to safe values
  // Warning banner NOT shown if data unavailable
}
```

---

## Future Enhancements

1. **Notification Push**: Send push notification on specific dates:
   - Day 1: "Month open, new expenses can be submitted"
   - Day 25: "5 days until deadline"
   - Day 29: "2 days until deadline"

2. **Quick Submit Button**: Add button to quick-submit all pending expenses

3. **Historical View**: Show submission history for previous months

4. **Email Reminder**: Send email reminder to agents 7 days before deadline

5. **Manager Dashboard**: Show agent submission statuses in manager view

6. **Auto-Close**: Automatically close month at month-end for locked month

---

## Troubleshooting

### Banner Not Showing

1. Check current date is > 5th of month
2. Verify month is not closed in database
3. Check API response: `isClosed` should be `false`
4. Verify timezone is correct for date calculation

### Banner Always Showing

1. Check if month is actually closed
2. Verify date calculation logic
3. Clear app cache and reload

### Incorrect Days Count

1. Verify system date/time is correct
2. Check date calculation in `_loadMonthlySubmissionStatus()`
3. Verify `DateTime.now()` returns current date

---

## API Integration Reference

**In lib/core/network/api_service.dart:**

```dart
static Future<Map<String, dynamic>> getExpenseMonthSummary(String month) =>
    get('/tp-expenses/month-summary', queryParams: {'month': month});
```

This method is already available and used throughout the app for expense summaries.

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | 2026-04-07 | Initial implementation |
| | | - Deadline warning banner |
| | | - Smart color coding |
| | | - Days countdown display |
| | | - Submission status integration |

