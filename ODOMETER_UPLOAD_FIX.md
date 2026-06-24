# Expense Approval Image Upload - Implementation Summary

## Issues Fixed ✅

### 1. **Odometer Photo Policy Violation Error**
**Problem:** Users uploading odometer photos still received "policy violation documents not uploaded" error.

**Root Cause:** The validation was running BEFORE photos were uploaded, so the backend received `null` for photo URLs.

**Fix Applied:**
- Reordered `add_tp_expense_page.dart` `_submit()` method
- **NEW FLOW:**
  1. ✅ Upload odometer photos FIRST → get actual URLs
  2. ✅ Upload travel ticket FIRST → get actual URL  
  3. ✅ Validate WITH the uploaded URLs
  4. ✅ Submit expense

**File Updated:** `flutter_app/lib/pages/tp_expenses/add_tp_expense_page.dart`

---

## New Feature: Approval Document Upload 📸

### **What's New?**
Managers, CA (Chartered Accountants), and RBE (Regional Business Executives) can now **upload supporting images directly while approving expenses**.

### **How It Works:**

#### **Approval Screen Updates:**
1. **New Section:** "Approval Documents"
   - Pick button: `+ Add Approval Images`
   - Upload multiple images
   - Preview selected images
   - Remove unwanted images before upload

2. **Upload Process:**
   - Select images → they appear in preview
   - Click "Submit Review" or "Reject All"
   - Images upload automatically to the backend
   - Approval documents saved to expense record
   - Success confirmation shown

3. **Document Types:**
   - Attachment Type = 3 (Approval documents)
   - Stored in `tp_expense_documents` table
   - Associated with the expense for audit trail

### **Supported Roles:**
- Role 1: Finance Admin/Controller
- Role 2: General Finance Manager
- Role 6: Manager (field)
- Role 18: Approval Authority
- Role 19: Approver

### **File Updated:** `flutter_app/lib/views/tp_expenses/expense_approvals_view.dart`

---

## Technical Implementation

### **Backend Endpoints Used:**

#### **1. Document Addition - `POST /api/tp-expenses/:id/documents`**
```json
{
  "attachmentType": 3,
  "attachmentUrl": "/uploads/te-files/...",
  "fileName": "approval_image.jpg"
}
```
Response: Saved to `tp_expense_documents` table

#### **2. File Upload - `POST /api/uploads/te-files`**
Uses `ApiService.uploadTeFile()` to upload to `/uploads/te-files/`

### **Flutter Side:**
```dart
// Image selection via ImagePicker.pickMultiImage()
final images = await _imagePicker.pickMultiImage(imageQuality: 85);

// Upload and save
for (final image in images) {
  // 1. Upload to backend
  final uploadRes = await ApiService.uploadTeFile(imageBytes, fileName);
  
  // 2. Save document reference
  final docRes = await ApiService.post(
    '/tp-expenses/\${expenseId}/documents',
    { 'attachmentType': 3, 'attachmentUrl': uploadRes['url'], 'fileName': fileName },
    auth: true,
  );
}
```

---

## Migration Required

**None** - All backend tables and migrations already exist:
- `tp_expense_documents` table (has `attachment_type`, `attachment_url`, `uploaded_by`)
- `/uploads/te-files/` directory (for TEFile uploads)
- `POST /:id/documents` endpoint already implemented

---

## Testing Checklist

- [ ] Login as Manager (role 1, 2, 6, 18, or 19)
- [ ] Go to Expense Approvals
- [ ] Select an expense to review
- [ ] Click "+ Add Approval Images"
- [ ] Select 1+ images from camera/gallery
- [ ] Verify images show in preview
- [ ] Click remove (×) on an image - verify it's removed
- [ ] Click "Submit Review" or "Reject All"
- [ ] Verify upload progress indicator appears
- [ ] Verify success message after upload
- [ ] Verify images persist when re-opening the expense
- [ ] Verify images appear in "Attachments" section

---

## Files Modified

1. **`flutter_app/lib/pages/tp_expenses/add_tp_expense_page.dart`**
   - Reordered `_submit()` to upload photos before validation
   - Lines 248-348 restructured

2. **`flutter_app/lib/views/tp_expenses/expense_approvals_view.dart`**
   - Added `import 'dart:io'` for File handling
   - Added `import 'package:image_picker/image_picker.dart'`
   - Added state: `_selectedImages`, `_isUploadingImages`
   - New methods: `_pickApprovalImage()`, `_uploadApprovalImages()`, `_showError()`, `_showSuccess()`
   - Updated UI: Image selection, preview, upload in detail panel
   - Updated `_submit()`: Now uploads images before approval submission

---

## Error Handling

### **Upload Errors:**
- Individual image upload fails → Stop, show error, allow retry
- Document save fails → Stop, show error, images cleared
- Network errors → Caught and displayed to user

### **Success Flow:**
- All images uploaded ✓
- All documents saved ✓
- Success notification shown ✓
- Images cleared for next approval ✓

---

## Notes

- **File Size:** Individual image uploads limited to 5 MB
- **Format:** JPEG, PNG, HEIC, HEIF supported
- **Quality:** Compressed to 85% for upload efficiency
- **Attachment Type:** Set to 3 (approval documents) - searchable later
- **Timestamps:** Created at stored in database for audit trail

---

## Future Enhancements (Optional)

- Allow managers to view upload history
- Download all approval documents as ZIP
- Email approval documents along with approval notification
- Add document type selector (Invoice, Receipt, Invoice, Photo, etc.)

