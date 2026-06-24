# GST & Lodging Attachment Implementation - Complete Setup

## Summary of Changes

The system now fully supports GST number input and lodging receipt/proof file uploads for T&E expenses on web.

---

## 1. Frontend Changes (Flutter)

### File: `lib/pages/tp_expenses/add_tp_expense_page.dart`

**Key Changes:**
- Added file picker for web-based lodging attachment upload
- Uses `file.bytes` instead of `file.path` for web compatibility
- Added state variables:
  - `_attachmentBytes` - Stores file bytes
  - `_attachmentFileName` - Stores original filename
  
**Features:**
- When lodging amount > 0, shows GST field and file upload button
- GST validation: `27AAPPL1234A1Z5` format
- Accepted file types: PDF, JPG, JPEG, PNG, DOC, DOCX
- File size limit: 10 MB
- Displays filename with green checkmark when uploaded

**Upload Flow:**
1. File picker opens when user taps "Tap to upload receipt"
2. File bytes are stored in state
3. On submit, bytes are uploaded to `/tp-expenses/upload-lodging`
4. Backend returns URL
5. URL is stored in database as `lodging_attachment_url`
6. GST number is also stored as `gst_number`

---

## 2. Backend Changes

### File: `backend/src/routes/tpExpenses.js`

**New Endpoint Added:**
```
POST /api/tp-expenses/upload-lodging
```

**Details:**
- Accepts file via multipart form data
- Field name: `lodgingAttachment`
- Allowed types: PDF, JPG, JPEG, PNG, DOC, DOCX
- File size limit: 10 MB
- Saves to: `backend/uploads/lodging/`
- Returns: `{ success: true, url: '/uploads/lodging/lodging_...', fileName: '...' }`

**Storage Setup:**
- Multer configuration with disk storage
- Auto-generated filenames: `lodging_${timestamp}_${random}.ext`
- Directory auto-created if doesn't exist

---

## 3. Database Migration

### File: `backend/migrations/043_lodging_attachment_url.sql`

**Changes:**
- Adds `lodging_attachment_url` column to `tp_expenses` table
- Updates validation trigger to accept URLs (not just file paths)
- Creates index for URL queries
- Maintains backward compatibility with `lodging_attachment_path`

**To Apply:**
```bash
cd backend
node migrate.js
```

---

## 4. API Payload Structure

When submitting an expense with lodging:

```json
{
  "tourPlanId": 123,
  "expenseDate": "2026-04-16",
  "lodging": 2500,
  "gst_number": "27AAPPL1234A1Z5",
  "lodging_attachment_url": "/uploads/lodging/lodging_1713247280000_abc123.pdf",
  // ... other fields
}
```

---

## 5. Validation Rules

**GST Validation:**
- Required when lodging > 0
- Format: 15 characters
- Pattern: `^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[A-Z0-9]{3}$`
- Auto-converts to uppercase
- Example: `27AAPPL1234A1Z5`

**Attachment Validation:**
- Required when lodging > 0
- Accepted formats: PDF, JPG, PNG, DOC, DOCX
- Max size: 10 MB
- Auto-validates on file selection

---

## 6. Next Steps - Display in Expenses Card

To show the lodging attachment in the expenses card (similar to odometer images):

### Steps:
1. Find the expenses list/details view component
2. Add a section below other attachments:
   ```dart
   if (expense.lodgingAttachmentUrl != null)
     GestureDetector(
       onTap: () => launchUrl(Uri.parse(expense.lodgingAttachmentUrl!)),
       child: ListTile(
         leading: Icon(Icons.receipt),
         title: Text('Lodging Receipt'),
         subtitle: Text('GST: ${expense.gstNumber}'),
         trailing: Icon(Icons.open_in_new),
       ),
     )
   ```

3. Add to expenses display widget similar to odometer photos

---

## 7. Testing

**To test the complete flow:**

1. **Frontend:**
   - Enter lodging amount > 0
   - GST field and file upload appear
   - Upload a PDF/image file
   - See green checkmark and filename
   - Submit expense

2. **Backend:**
   - Check `/uploads/lodging/` folder for uploaded file
   - Verify database has `lodging_attachment_url` and `gst_number` fields populated
   - Check API response includes the URL

3. **Display:**
   - In expenses list, lodging attachment should display with GST number and file link

---

## 8. Error Handling

**User Facing:**
- "GST number is required" - if lodging > 0 and GST empty
- "Invalid GST format" - if GST doesn't match pattern
- "Please upload a lodging receipt/proof" - if file not selected
- "Failed to upload lodging receipt: [error]" - if upload fails

**Database Level:**
- Trigger prevents saving invalid GST format
- Trigger requires both GST and attachment when lodging > 0
- Indexes optimize queries for both columns

---

## Files Modified/Created

- ✅ `flutter_app/lib/pages/tp_expenses/add_tp_expense_page.dart` - Updated with file upload
- ✅ `backend/src/routes/tpExpenses.js` - Added lodging upload endpoint
- ✅ `backend/migrations/043_lodging_ attachment_url.sql` - New migration file
- ⏳ Expenses display component - Still needs implementation for showing attachment

---

## Notes

- Web-only currently uses bytes (not file paths) for Flutter web compatibility
- Mobile support can be added by checking for `file.path` existence
- Static middleware must serve `/uploads` folder: `app.use('/uploads', express.static(path.join(__dirname, '../uploads')));`
- Once migration runs, existing expenses won't be affected (columns nullable)
