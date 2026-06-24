# Expense Approval - Role-Based Image Upload Access

## Updated Behavior 📋

### **Role-Based Upload Control**

#### **Roles 1, 2, 6: Finance/Manager (VIEW ONLY)**
- Can see field agent's uploaded images ✓
- **CANNOT** upload new approval images ✗
- Full approval capabilities for line items
- Can approve/reject/flag expenses

```
┌─────────────────────────────────┐
│    EXPENSE APPROVAL PANEL       │
├─────────────────────────────────┤
│ Line Items Review               │
│ ├─ Food Allowance [✓]          │
│ ├─ Convention [✓]               │
│ └─ Lodging [✗]                  │
├─────────────────────────────────┤
│ Approval Remarks                │
│ [Text field for comments]       │
├─────────────────────────────────┤
│ Attachments (Field Agent)        │
│ [View images only - no upload]  │
├─────────────────────────────────┤
│ [Reject All] [Submit Review]    │
└─────────────────────────────────┘
```

#### **Roles 18, 19: Approval Authority (FULL ACCESS)**
- Can see field agent's uploaded images ✓
- **CAN** upload additional approval images ✓
- Full approval capabilities for line items
- Can approve/reject/flag expenses

```
┌─────────────────────────────────┐
│    EXPENSE APPROVAL PANEL       │
├─────────────────────────────────┤
│ Line Items Review               │
│ ├─ Food Allowance [✓]          │
│ ├─ Convention [✓]               │
│ └─ Lodging [✗]                  │
├─────────────────────────────────┤
│ Approval Remarks                │
│ [Text field for comments]       │
├─────────────────────────────────┤
│ Attachments (Field Agent)        │
│ [View images only]              │
├─────────────────────────────────┤
│ Approval Documents              │
│ [+ Add Approval Images] ← NEW   │
│ [Multi-image picker]            │
├─────────────────────────────────┤
│ [Reject All] [Submit Review]    │
└─────────────────────────────────┘
```

---

## Implementation Details

### **Code Change:**
```dart
// In _DetailPanelState
bool get _canUploadApprovalImages => [18, 19].contains(widget.roleId);

// In build() method
if (_canUploadApprovalImages) ...[
  // Show upload button
  // Show image preview
  // Show image picker
]
```

### **Role Mapping:**
| Role ID | Role Name | Can Upload Approval Images |
|---------|-----------|---------------------------|
| 1 | Finance Admin/Controller | ❌ No |
| 2 | Finance Manager | ❌ No |
| 6 | Field Manager | ❌ No |
| 18 | Approval Authority | ✅ Yes |
| 19 | Approver | ✅ Yes |

---

## User Experience

### **For Finance Managers (Roles 1, 2, 6):**
1. ✅ Open expense approval
2. ✅ Review line items
3. ✅ Add remarks
4. ✅ View existing attachments
5. ✅ Approve/Reject/Flag
6. ❌ Cannot add new images

### **For Approval Authority (Roles 18, 19):**
1. ✅ Open expense approval
2. ✅ Review line items
3. ✅ Add remarks
4. ✅ View existing attachments
5. ✅ Click "+ Add Approval Images"
6. ✅ Select multiple images
7. ✅ Preview before submit
8. ✅ Auto-upload on approval submission
9. ✅ Approve/Reject/Flag

---

## Files Modified

1. **`flutter_app/lib/views/tp_expenses/expense_approvals_view.dart`**
   - Added `roleId` parameter to `ExpenseApprovalsView`
   - Added `roleId` parameter to `_DetailPanel` 
   - Added `_canUploadApprovalImages` getter
   - Wrapped upload section with `if (_canUploadApprovalImages)`
   - Pass `roleId` to both `_DetailPanel` instances (wide and mobile)

2. **`flutter_app/lib/pages/tp_expenses/expense_approvals_page.dart`**
   - Added `roleId: _roleId` when calling `ExpenseApprovalsView`

---

## Testing Checklist

### **Test as Role 1, 2, or 6 (Finance Manager):**
- [ ] Login and go to Expense Approvals
- [ ] Select an expense
- [ ] Verify "+ Add Approval Images" button is NOT visible
- [ ] Verify existing attachments ARE visible
- [ ] Can still approve/reject/flag expense
- [ ] Remarks field works

### **Test as Role 18 or 19 (Approval Authority):**
- [ ] Login and go to Expense Approvals
- [ ] Select an expense
- [ ] Verify "+ Add Approval Images" button IS visible
- [ ] Click button, select images
- [ ] See image preview with remove option (×)
- [ ] Click "Submit Review"
- [ ] Verify images upload successfully
- [ ] Verify success notification

---

## Access Control Logic

```
User Role → Can Upload Approval Images?
├─ 1  (Finance Admin)     → NO
├─ 2  (Finance Manager)   → NO
├─ 6  (Field Manager)     → NO
├─ 18 (Approval Authority)→ YES ✓
└─ 19 (Approver)          → YES ✓
```

---

## Summary

✅ **Role-based access control implemented**
- Finance managers (1,2,6): View-only access to attachments
- Approval authority (18,19): Full upload capability

✅ **All existing functionality preserved**
- Line item approval/rejection/flagging
- Remarks field
- Approval flow

✅ **No breaking changes**
- Backward compatible
- Gracefully hides upload when not authorized

