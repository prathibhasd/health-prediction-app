# Report Visit Form Submission - Testing & Verification Guide

## Overview
This guide helps verify that the Report Visit form submission fix is working correctly. The issue was that form data was not being saved properly or reflected when viewing the report again.

## Test Environment Setup

### Prerequisites
- Flutter app running on emulator/device
- Test API running and accessible
- WiFi/network connection available
- Terminal with Flutter DevTools access (optional but recommended)

### Enabling Debug Logs
To view submission logs during testing:

1. **Option 1: Terminal with Dart DevTools**
   ```bash
   flutter run
   # Then in the console, you'll see all log output
   # Filter for [ReportVisit] or [ReportVisits] tags
   ```

2. **Option 2: VS Code Debug Console**
   - Open Debug Console in VS Code
   - Filter logs by searching for `[ReportVisit]`

## Test Cases

### Test Case 1: Successful Form Submission
**Objective:** Verify form submission succeeds and data is saved

**Prerequisites:**
- User logged in
- At least one tour plan available for today
- Network connection working

**Steps:**
1. Navigate to "Report Visits"
2. Select today's date on calendar
3. Click "Update Report" for any tour plan
4. Fill in required fields:
   - Quantity Collected: Enter any number (e.g., 50)
   - Number of Boxes: Enter any number (e.g., 5)
   - Number of Units: Enter any number (e.g., 10)
   - Number of Litres: Enter any decimal (e.g., 2.5)
   - Select a Warehouse from dropdown
5. Click "Submit Report"
6. **Verify:** Loading indicator shows "Submitting..."
7. Wait for success dialog
8. **Verify:** Success dialog shows "Report submitted successfully"
9. Tap OK
10. **Verify:** Form closes and returns to calendar view
11. **Verify:** Calendar still shows the same date selected
12. **Verify:** No error messages appear

**Expected Console Logs:**
```
[ReportVisit] Starting form submission - isNewReport: true, planId: <id>
[ReportVisit] Request payload: quantityCollected=50, price=null, boxes=5, units=10, litres=2.5, warehouseId=<id>
[ReportVisit] Posting to /report-visits/visit/add
[ReportVisit] API Response - success: true, error: null
[ReportVisit] Submission successful
[ReportVisits] Form submitted successfully, refreshing data
[ReportVisits] Checking saved reports for date: 2026-04-21
[ReportVisits] Found 1 saved reports for 2026-04-21
```

**Success Criteria:**
- [ ] Loading indicator displays during submission
- [ ] Success dialog appears
- [ ] Form closes after user confirms
- [ ] Returns to list view
- [ ] No errors in console

---

### Test Case 2: Verify Data Persistence (Immediate Refresh)
**Objective:** Confirm that submitted data appears in the list immediately

**Prerequisites:**
- Just completed Test Case 1
- Still on calendar view

**Steps:**
1. The calendar should show the selected date
2. You should see a save indicator or the tour plan status changed
3. (Optional) Scroll through the list to verify data shows

**Expected Behavior:**
- Data appears immediately without needing to manually refresh
- No network errors occur during refresh

**Success Criteria:**
- [ ] List updates automatically
- [ ] New/updated data is visible
- [ ] No manual refresh needed

---

### Test Case 3: Network Error Handling with Retry
**Objective:** Verify error handling and retry mechanism

**Prerequisites:**
- On the form page, ready to submit

**Steps:**
1. Turn OFF WiFi/network connection
2. Fill in all required fields
3. Click "Submit Report"
4. **Wait for error dialog** (should appear after ~30 seconds timeout)
5. **Verify:** Error dialog shows message (either "Failed to connect" or similar)
6. **Verify:** "Retry" button is present
7. Turn WiFi back ON
8. Click "Retry"
9. **Verify:** Loading indicator shows again
10. **Verify:** Success dialog appears (after successful resubmission)
11. Tap OK
12. **Verify:** Form closes

**Expected Console Logs (on retry):**
```
[ReportVisit] Starting form submission - isNewReport: true, planId: <id>
[ReportVisit] API Response - success: false, error: "Failed to make HTTP request"
[ReportVisit] API error: Failed to make HTTP request
[ReportVisit] Starting form submission - isNewReport: true, planId: <id>  (after retry)
[ReportVisit] API Response - success: true, error: null
[ReportVisit] Submission successful
```

**Success Criteria:**
- [ ] Error dialog appears with proper message
- [ ] "Retry" button is visible and functional
- [ ] Resubmission succeeds after network restored
- [ ] Form closes successfully

---

### Test Case 4: API Validation Error
**Objective:** Verify handling of API validation errors

**Prerequisites:**
- Network connection working
- On the form page

**Steps:**
1. Fill in only Quantity Collected field (leave others empty)
2. Click "Submit Report"
3. **Verify:** Form attempts submission (loading shows)
4. **Verify:** Error dialog appears with validation message
5. **Verify:** Error message is clear and helpful
6. Click "Retry"
7. Fill in all required fields properly
8. Click "Submit Report"
9. **Verify:** Submission succeeds

**Expected Error:** Something like "Validation failed: Number of Boxes is required"

**Success Criteria:**
- [ ] Validation errors are displayed clearly
- [ ] Error message explains what's wrong
- [ ] Retry works as expected
- [ ] Form can be resubmitted after fixing errors

---

### Test Case 5: Form Close Without Submission
**Objective:** Verify that closing form without submission works cleanly

**Prerequisites:**
- On the form page
- Have not submitted

**Steps:**
1. Start filling in the form (enter some data)
2. Click the back button (← arrow) in the header
3. **Verify:** Form closes immediately
4. **Verify:** No error dialogs appear
5. **Verify:** Returns to calendar view
6. **Verify:** No "success" indicators appear

**Expected Console Logs:**
```
[ReportVisits] Form closed without submission
[ReportVisits] Checking saved reports for date: 2026-04-21
[ReportVisits] Found <n> saved reports for 2026-04-21
```

**Success Criteria:**
- [ ] Form closes cleanly
- [ ] No errors appear
- [ ] List refreshes data (for any previously saved reports)
- [ ] No unwanted state changes

---

### Test Case 6: Multiple Submissions in Sequence
**Objective:** Verify app handles multiple submissions without issues

**Prerequisites:**
- Multiple tour plans available
- Network working

**Steps:**
1. Submit report for Plan 1
2. **Wait for success and close**
3. Submit report for Plan 2
4. **Wait for success and close**
5. Submit report for Plan 3
6. **Wait for success and close**
7. **Verify:** All three reports appear in list
8. **Verify:** No data corruption or loss

**Expected Console Logs:**
```
[ReportVisit] Starting form submission - isNewReport: true, planId: plan_1
[ReportVisit] Submission successful
[ReportVisits] Checking saved reports for date: 2026-04-21
[ReportVisit] Starting form submission - isNewReport: true, planId: plan_2
[ReportVisit] Submission successful
[ReportVisits] Checking saved reports for date: 2026-04-21
[ReportVisit] Starting form submission - isNewReport: true, planId: plan_3
[ReportVisit] Submission successful
[ReportVisits] Checking saved reports for date: 2026-04-21
[ReportVisits] Found 3 saved reports for 2026-04-21
```

**Success Criteria:**
- [ ] All submissions succeed
- [ ] No timeout errors
- [ ] All data persisted correctly
- [ ] List shows all three entries

---

### Test Case 7: Edit Existing Report
**Objective:** Verify editing previously submitted report

**Prerequisites:**
- Have at least one previously submitted report
- Know which tour plan it belongs to

**Steps:**
1. Open Report Visits
2. Select the date when report was submitted
3. Locate the tour plan with the report
4. Click "Update Report"
5. Change some values (e.g., Quantity)
6. Click "Submit Report"
7. **Verify:** Success dialog appears
8. Tap OK
9. **Verify:** Changes are reflected in list

**Expected Behavior:**
- Form should recognize it's an edit (not new submission)
- API should use PUT endpoint instead of POST

**Success Criteria:**
- [ ] Existing data loads in form
- [ ] Changes are saved
- [ ] List updates with new values
- [ ] No duplicate entries created

---

### Test Case 8: Submission with Optional Fields
**Objective:** Verify optional fields don't block submission

**Prerequisites:**
- On the form page
- Only required fields filled

**Steps:**
1. Fill only required fields:
   - Quantity Collected
   - Number of Boxes
   - Number of Units
   - Number of Litres
   - Warehouse
2. Leave optional fields empty:
   - Price
   - Part-A/B/C Invoices
   - Documents
   - Location (GPS)
3. Click "Submit Report"
4. **Verify:** Submission succeeds despite empty optional fields
5. **Verify:** Success dialog appears

**Expected Console Logs:**
```
[ReportVisit] Request payload: quantityCollected=50, price=null, partAInvoicePrice=null, ...
```

**Success Criteria:**
- [ ] Form accepts null/empty optional fields
- [ ] Submission succeeds
- [ ] No validation errors for optional fields

---

## Automated Testing Checklist

### Pre-Submission
- [ ] Network is connected
- [ ] Form validates required fields
- [ ] TextEditingControllers have proper values
- [ ] Logging shows request payload

### During Submission
- [ ] `_isSubmitting` flag is set
- [ ] Loading indicator appears
- [ ] Submit button is disabled
- [ ] User can't navigate away

### Post-Submission (Success)
- [ ] API returns `success: true`
- [ ] 500ms delay occurs for persistence
- [ ] Success dialog shows
- [ ] Form pops with `true` return value
- [ ] List screen receives `true` flag
- [ ] List waits 500ms before refresh
- [ ] `_checkSavedReports()` is called
- [ ] `_hasSavedReport` flag updates

### Post-Submission (Failure)
- [ ] API returns `success: false`
- [ ] Error dialog shows with message
- [ ] "Retry" button is available
- [ ] `_isSubmitting` flag is reset
- [ ] User can retry submission

### Error Scenarios
- [ ] Network timeout → error dialog with retry
- [ ] Invalid validation → specific error message
- [ ] Unmounted widget → graceful handling (no crashes)
- [ ] Rapid submissions → prevented by `_isSubmitting` flag

---

## Performance Benchmarks

### Expected Timings
- Network request: 2-5 seconds (typical)
- Backend processing: ~200-500ms
- UI update delay: 500-800ms (total user-facing wait)
- List refresh: <500ms

### Performance Checklist
- [ ] Form submission doesn't freeze UI
- [ ] Loading indicator smoothly animates
- [ ] Success dialog appears within 10 seconds
- [ ] List refreshes without visible lag
- [ ] No memory leaks on repeated submissions

---

## Troubleshooting

### Issue: Success dialog doesn't appear
**Possible Causes:**
1. API response is not successful (check logs for `success: true`)
2. Widget unmounted (check logs for "unmounted" messages)
3. Network timeout

**Resolution:**
- Check console logs for API response
- Verify network connectivity
- Check backend API is responding correctly

### Issue: List doesn't update after submission
**Possible Causes:**
1. `_checkSavedReports()` is not being called
2. API response has wrong data
3. State update didn't trigger rebuild

**Resolution:**
- Check logs for `[ReportVisits] Checking saved reports`
- Verify API endpoint `/report-visits/day` is working
- Check if `setState()` was called with `_hasSavedReport = true`

### Issue: Retry button doesn't work
**Possible Causes:**
1. Error dialog closed before retry clicked
2. `_isSubmitting` flag not reset
3. Exception in retry handler

**Resolution:**
- Check if error dialog has "Retry" action
- Verify `_isSubmitting` is reset after error
- Check console for exception logs

### Issue: Form freezes on submission
**Possible Causes:**
1. Network request hanging
2. API timeout not set properly
3. Exception causing infinite loop

**Resolution:**
- Check network connectivity
- Verify timeout is set to 30 seconds
- Look for exception stack traces in logs

---

## Log Analysis Template

When troubleshooting, collect logs matching these patterns:

```
# Successful submission
[ReportVisit] Starting form submission
[ReportVisit] Request payload:
[ReportVisit] Posting to /report-visits/visit/add
[ReportVisit] API Response - success: true
[ReportVisit] Submission successful
[ReportVisits] Form submitted successfully, refreshing data
[ReportVisits] Checking saved reports for date:
[ReportVisits] Found X saved reports

# Failed submission
[ReportVisit] API Response - success: false, error: <message>
[ReportVisit] API error: <message>

# Exceptions
[ReportVisit] Exception during submission: <error>
[ReportVisit] stack trace: <trace>
```

---

## Sign-Off

After completing all test cases above, the fix is verified as working correctly.

**Tested By:** _______________  
**Date:** _______________  
**Result:** ✅ PASS / ❌ FAIL

**Comments:**
_______________________________________________
_______________________________________________
