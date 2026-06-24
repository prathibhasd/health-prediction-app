# Lodging GST Validation Implementation Guide

**Date:** April 16, 2026  
**Feature:** GST Validation for Lodging Expenses with File Attachment  
**Status:** ✅ Implemented

---

## Overview

This implementation adds GST (Goods and Services Tax) validation to the lodging expense form in the Travel & Expense application. When a user enters a lodging amount, they must:

1. **Upload a receipt/proof** - Support for PDF, JPG, PNG, DOC/DOCX formats
2. **Enter GST number** - Must follow Indian GST format
3. **Validate GST format** - Automatic validation with helpful error messages

---

## Implementation Details

### 1. **Frontend (Flutter) Changes**

#### File: `lib/views/te_expenses/expense_form_screen.dart`

**Added Functionality:**

- **GST Validation Functions** (lines 23-37):
  - `isValidGST(String gstNumber)` - Validates GST format
  - `validateGSTNumber(String? value)` - Form validator with error messages

- **New State Variables**:
  - `_gstCtrl` - TextEditingController for GST input
  - `_lodgingAttachment` - File object for uploaded receipt
  - `_attachmentFileName` - Display name of attached file

- **File Picker Method** (lines 103-120):
  - `_pickLodgingAttachment()` - Handles file selection using file_picker package

- **Lodging Details Section** (lines 283-407):
  - `_buildLodgingDetailsSection()` - Conditional UI that appears when lodging amount > 0
  - Displays GST number input field with validation
  - Shows file upload widget with visual feedback

- **Submit Validation Logic** (lines 129-141):
  - Validates GST number if lodging amount is entered
  - Requires file attachment before submission
  - Returns specific error messages

- **API Request Enhancement** (lines 163-169):
  - Adds `gst_number` field to request body
  - Includes `lodging_attachment_path` when lodging is present

#### File: `lib/utils/gst_validator.dart` (NEW)

Reusable GST validation utilities for use across the application:

```dart
// Core validation
bool isValidGST(String gstNumber)
String? validateGSTNumber(String? value)

// Utilities
String formatGSTNumber(String gstNumber)
String? getStateCodeFromGST(String gstNumber)
String? getPanPrefixFromGST(String gstNumber)
```

### 2. **GST Format Specification**

**Pattern:** `^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[A-Z0-9]{3}$`

**Breakdown:**
- **2 digits** - State code (01-37)
- **5 uppercase letters** - PAN prefix
- **4 digits** - Entity identification
- **1 uppercase letter** - Check digit
- **3 alphanumeric** - Entity reference

**Example:** `27AAPPL1234A1Z5`

### 3. **Validation Rules**

| Rule | Error Message |
|------|---------------|
| Empty GST | "GST number is required" |
| Invalid format | "Invalid GST format (e.g., 27AAPPL1234A1Z5)" |
| Missing file | "Please upload a lodging receipt/proof." |
| File not selected | Upload button shows pending state |

### 4. **File Attachment Specifications**

**Supported Formats:** PDF, JPG, JPEG, PNG, DOC, DOCX  
**Max Size:** 10 MB (displayed in UI)  
**Storage:** Local file path stored in request

**Visual Feedback:**
- ✅ **Uploaded:** Green border, check icon, filename displayed
- ⏳ **Pending:** Default border, cloud icon, placeholder text

---

## UI/UX Features

### Conditional Display
- GST and file upload fields **only appear when lodging amount > 0**
- Automatically hidden when lodging is cleared
- Reduces form clutter for other expense types

### Input Validation
- **Auto-uppercase:** GST input automatically converts to uppercase
- **Format guidance:** Placeholder shows example: `27AAPPL1234A1Z5`
- **Real-time validation:** Validated on form submission

### User Feedback
- Clear error messages for each validation failure
- Green checkmark confirms successful file upload
- Error banner displays issues before submission

---

## API Changes

### Request Body Enhancement

```json
{
  "expense_date": "2026-04-16",
  "zone": "Metro",
  "food": 500,
  "convention": 0,
  "tel_fax": 0,
  "lodging": 2500,
  "sundry": 0,
  "description": "Conference stay",
  "bill_available": true,
  "gst_number": "27AAPPL1234A1Z5",          // NEW - Only if lodging > 0
  "lodging_attachment_path": "/path/to/file.pdf"  // NEW - Only if lodging > 0
}
```

---

## Backend Implementation (Node.js/Express)

### Migration Required

Create migration to add GST column:

```sql
ALTER TABLE tp_expenses ADD COLUMN gst_number VARCHAR(15);
ALTER TABLE tp_expenses ADD COLUMN lodging_attachment_path TEXT;
ALTER TABLE tp_expenses ALTER COLUMN gst_number SET DEFAULT NULL;
ALTER TABLE tp_expenses ALTER COLUMN lodging_attachment_path SET DEFAULT NULL;
```

### API Validation

```javascript
// backend/src/utils/gst_validator.js
function isValidGST(gstin) {
  const regex = /^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[A-Z0-9]{3}$/;
  return regex.test(gstin);
}

function validateLodgingExpense(lodging, gstNumber, attachmentPath) {
  if (lodging && lodging > 0) {
    if (!gstNumber || !gstNumber.trim()) {
      throw new Error('GST number is required for lodging expenses');
    }
    if (!isValidGST(gstNumber)) {
      throw new Error('Invalid GST format');
    }
    if (!attachmentPath) {
      throw new Error('Lodging receipt is required');
    }
  }
  return true;
}
```

### API Endpoint Update

```javascript
// routes/expenses.js
router.post('/tp-expenses', async (req, res) => {
  const { lodging, gst_number, lodging_attachment_path } = req.body;

  // Validate GST if lodging is present
  validateLodgingExpense(lodging, gst_number, lodging_attachment_path);

  // Handle file upload
  if (lodging_attachment_path) {
    const finalPath = handleFileUpload(lodging_attachment_path);
    req.body.lodging_attachment_path = finalPath;
  }

  // Save expense with GST and attachment details
  const expense = await db.query(
    `INSERT INTO tp_expenses (..., gst_number, lodging_attachment_path) 
     VALUES (..., $1, $2)`,
    [gst_number, lodging_attachment_path]
  );

  res.json(expense);
});
```

---

## Testing Checklist

- [ ] GST validation works with valid format
- [ ] Invalid GST shows error message
- [ ] File upload works for all supported formats
- [ ] File upload shows success state
- [ ] Validation fails if GST is empty
- [ ] Validation fails if file is not attached
- [ ] Fields hidden when lodging amount is 0
- [ ] Fields appear when lodging amount > 0
- [ ] API receives GST and attachment path
- [ ] Form clears after successful submission
- [ ] Error banner displays correctly
- [ ] Mobile responsive design works

---

## Reusable Validation

The `lib/utils/gst_validator.dart` module can be imported and used anywhere:

```dart
import '../../utils/gst_validator.dart';

// In any form
TextFormField(
  validator: validateGSTNumber,
)

// Manual validation
if (isValidGST(userInput)) {
  // Process valid GST
}

// Formatting
final formatted = formatGSTNumber(userInput);

// Extract state code
final stateCode = getStateCodeFromGST(gstNumber);
```

---

## Dependencies

**Flutter Package:** `file_picker: ^6.1.1` ✅ Already in pubspec.yaml

**Installation (if needed):**
```bash
flutter pub add file_picker
```

---

## Troubleshooting

### Issue: File picker not showing
- **Solution:** Ensure platform-specific permissions are configured
  - **Android:** `android:name="android.permission.READ_EXTERNAL_STORAGE"` in AndroidManifest.xml
  - **iOS:** `NSPhotoLibraryUsageDescription` in Info.plist

### Issue: GST validation failing
- **Solution:** Ensure input is uppercase. The app auto-converts, but check backend validation

### Issue: File attachment not uploading
- **Solution:** Verify file path is valid and API endpoint supports multipart/form-data

---

## Future Enhancements

1. **Document Verification** - OCR to extract GST from receipt automatically
2. **Real-time GST Lookup** - Verify GST number against GST Council database
3. **Drag & Drop** - Support drag-and-drop file upload
4. **Multiple Attachments** - Allow multiple supporting documents
5. **Signature Capture** - Digital signature for lodging approval
6. **Offline Mode** - Store attachments locally for offline sync

---

## Files Modified/Created

| File | Type | Changes |
|------|------|---------|
| `lib/views/te_expenses/expense_form_screen.dart` | Modified | Added GST field, validation, file upload UI |
| `lib/utils/gst_validator.dart` | Created | Reusable GST validation functions |

---

## References

- **Indian GST Format:** [GST Council Guidelines](https://www.gst.gov.in/)
- **File Picker Package:** [pub.dev/packages/file_picker](https://pub.dev/packages/file_picker)
- **Flutter Form Validation:** [Flutter Input Validation](https://docs.flutter.dev/cookbook/forms/validation)

---

**Implementation Date:** April 16, 2026  
**Completed By:** Copilot  
**Status:** ✅ Ready for Testing
