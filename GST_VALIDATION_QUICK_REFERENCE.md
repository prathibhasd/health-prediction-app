# GST Validation & Lodging Attachment - Quick Reference

**Implementation Date:** April 16, 2026  
**Status:** ✅ Complete

---

## 🎯 Quick Summary

When users add **lodging amount** to their Travel & Expense claim, they must:
1. ✅ **Upload a receipt** (PDF, JPG, PNG, DOC)
2. ✅ **Enter GST number** (Format: `27AAPPL1234A1Z5`)
3. ✅ **Pass validation** before submission

---

## 📋 What Changed

### Frontend (Flutter)
✅ **File:** `lib/views/te_expenses/expense_form_screen.dart`
- Added GST input field
- Added file upload widget
- Conditional display when lodging > 0
- Valid on submit

✅ **File:** `lib/utils/gst_validator.dart` (NEW)
- Reusable GST validation functions
- Can be imported anywhere in the app

### Backend (Node.js)
✅ **File:** `backend/src/utils/gst_validator.js` (NEW)
- Server-side validation
- Middleware integration
- Utility functions

✅ **File:** `backend/migrations/041_tp_expenses_gst_lodging.sql` (NEW)
- Database schema updates
- Constraints & triggers

✅ **File:** `backend/src/routes/tp-expenses-gst-example.js` (NEW)
- API integration examples
- CRUD operations

---

## 🧪 Testing the Feature

### 1. Test GST Validation
```dart
// Frontend - test GST validation
import '../../utils/gst_validator.dart';

print(isValidGST('27AAPPL1234A1Z5'));  // true
print(isValidGST('invalid'));           // false
```

### 2. Test API Request
```bash
curl -X POST http://localhost:3000/api/tp-expenses \
  -H "Content-Type: application/json" \
  -d '{
    "expense_date": "2026-04-16",
    "zone": "Metro",
    "lodging": 2500,
    "gst_number": "27AAPPL1234A1Z5",
    "lodging_attachment_path": "/uploads/receipt.pdf"
  }'
```

### 3. Invalid GST Submission
```bash
# Returns 400 error if GST is invalid
# Message: "Invalid GST format. Should be like: 27AAPPL1234A1Z5"
```

---

## 📁 Files Created/Modified

| File | Type | Purpose |
|------|------|---------|
| `lib/views/te_expenses/expense_form_screen.dart` | Modified | UI + validation |
| `lib/utils/gst_validator.dart` | **NEW** | Reusable validators |
| `backend/src/utils/gst_validator.js` | **NEW** | Server validators |
| `backend/migrations/041_tp_expenses_gst_lodging.sql` | **NEW** | DB schema |
| `backend/src/routes/tp-expenses-gst-example.js` | **NEW** | API examples |
| `GST_VALIDATION_IMPLEMENTATION.md` | **NEW** | Full docs |

---

## 🔧 Integration Steps

### For Frontend Developers
1. ✅ Already integrated in `expense_form_screen.dart`
2. Use `validateGSTNumber()` from `gst_validator.dart` in other forms if needed
3. No additional setup required

### For Backend Developers
1. Run migration: `041_tp_expenses_gst_lodging.sql`
2. Import validator: `require('../utils/gst_validator');`
3. Add middleware: `validateLodgingMiddleware`
4. Reference `tp-expenses-gst-example.js` for implementation examples

### For DevOps/Database Admins
1. **Backup database** before running migration
2. **Execute migration:** 
   ```bash
   psql -U postgres -d plasmagen_db -f migrations/041_tp_expenses_gst_lodging.sql
   ```
3. **Verify:** Check new columns exist
4. **Monitor:** Watch for constraint violations during deployment

---

## 📊 GST Format Breakdown

```
27AAPPL1234A1Z5
└─┬─┘ └─┬──────┘ └─┬─┘ └ ┘ └─┬─┘
  │    │        │     │   │
  │    │        │     │   └─ 3: Entity reference
  │    │        │     └───── 1: Check digit
  │    │        └────────── 4: Unique entity number
  │    └─────────────────── 5: PAN prefix
  └───────────────────────── 2: State code
```

**State Codes Example:**
- 01: Delhi
- 02: Andhra Pradesh
- 27: Maharashtra
- (Full list: https://www.gst.gov.in/)

---

## ✅ Validation Rules

| Scenario | Validation | Result |
|----------|-----------|--------|
| Lodging 0 | Nothing required | ✅ Pass (no fields shown) |
| Lodging > 0 + Valid GST + File | All present | ✅ Pass |
| Lodging > 0 + No GST | Missing | ❌ "GST required" |
| Lodging > 0 + Invalid GST | Format error | ❌ "Invalid format" |
| Lodging > 0 + No File | Missing | ❌ "Receipt required" |

---

## 🚀 Usage Examples

### Flutter
```dart
import 'package:flutter/material.dart';
import '../../utils/gst_validator.dart';

// In your form
TextFormField(
  validator: validateGSTNumber,
  inputFormatters: [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Z]'))
  ],
  onChanged: (value) {
    final formatted = formatGSTNumber(value);
    print('Formatted: $formatted');
  },
)
```

### Node.js
```javascript
const { validateLodgingExpense, validateLodgingMiddleware } = require('./utils/gst_validator');

// Use as middleware
router.post('/expenses', validateLodgingMiddleware, async (req, res) => {
  // req.body.gst_number is already formatted & validated
});

// Or manual validation
const validation = validateLodgingExpense(req.body);
if (!validation.isValid) {
  return res.status(400).json({ error: validation.error });
}
```

---

## 🐛 Troubleshooting

### Q: GST field doesn't appear?
- **Check:** Ensure lodging amount > 0
- **Fix:** Enter any lodging amount, fields will appear

### Q: "Invalid GST format" error?
- **Check:** Format should be exactly `27AAPPL1234A1Z5`
- **Fix:** Verify state code (01-37) and letters are uppercase

### Q: File upload not working?
- **Check:** Select file under 10 MB (PDF/JPG/PNG/DOC)
- **Fix:** Check Android/iOS permissions are enabled

### Q: Database migration failed?
- **Check:** Ensure PostgreSQL is running
- **Fix:** Run `psql -U postgres -d plasmagen_db` first

---

## 📞 Support Resources

- **GST Format:** https://www.gst.gov.in/
- **Flutter Docs:** https://docs.flutter.dev/
- **Node.js Docs:** https://nodejs.org/docs/
- **File Picker:** https://pub.dev/packages/file_picker
- **Implementation Guide:** `GST_VALIDATION_IMPLEMENTATION.md`

---

## ✨ Future Enhancements

- [ ] OCR extraction from receipt images
- [ ] GST Database lookup validation
- [ ] Batch file upload
- [ ] Digital signature capture
- [ ] Auto-format GST input
- [ ] Multi-language error messages

---

**Last Updated:** April 16, 2026  
**Maintainer:** Development Team  
**Status:** Production Ready ✅
