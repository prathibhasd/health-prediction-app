# PlasmaGen 2026 - Interview Questions & Answers

## FLUTTER UI INTERVIEW QUESTIONS

### 1. **Architecture & State Management**

**Q: Can you explain the state management approach in this Flutter app? Why wasn't Redux/Provider/Riverpod used?**

**A:** 
The app uses a **simple StatefulWidget pattern** combined with **service layer singletons** for state management. This was chosen because:

1. **Lightweight Requirements**: The app primarily needs to manage UI state (lists, loading flags, form data) without complex global state
2. **Performance**: Reduces overhead of provider packages for a feature-rich field operation app
3. **Simplicity**: Each page owns its state, making code easier to understand and debug
4. **Services as Singletons**: Business logic lives in singletons:
   - `PolicyCacheService` - Manages policy data (cached in Hive)
   - `EntitlementService` - Calculates travel allowances
   - `PolicyValidationService` - 6-layer validation pipeline
   - `ApiService` - Handles all HTTP requests with token auth

**Trade-off**: Rebuilds require calling `setState()` explicitly, but this gives fine-grained control and predictability.

---

### 2. **Routing Implementation**

**Q: How does the app handle routing? Explain the ShellRoute pattern and why it's useful.**

**A:**
The app uses **GoRouter** with a `ShellRoute` pattern:

```dart
// ShellRoute wraps dashboard routes with persistent sidebar
ShellRoute(
  builder: (context, state, child) => WebShellPage(child: child),
  routes: [
    GoRoute(path: '/dashboard', builder: ...),
    GoRoute(path: '/tour-plan/*', builder: ...),
    GoRoute(path: '/expenses/*', builder: ...),
    // ... 60+ more routes
  ]
)
```

**Benefits:**
- **Persistent Navigation**: Sidebar stays visible while content changes
- **Deep Linking**: URLs map directly to pages (e.g., `/tour-plan/123/edit`)
- **Auth Redirect**: Routes automatically redirect to `/login` if token invalid
- **Mobile Optimization**: `WebShellPage` conditionally hides sidebar on mobile/tablet

**Example Route Stack:**
```
/dashboard → Shows dashboard with sidebar
/dashboard/tour-plan/detail/123 → Shows tour plan detail in dashboard layout
/login → Bypasses shell, full-screen login
```

---

### 3. **Policy Validation Service - 6-Layer Pipeline**

**Q: Describe the multi-layer expense validation pipeline. How does it work end-to-end?**

**A:**
The `PolicyValidationService` validates expenses through 6 sequential layers:

```
Layer 1: Zone Classification
├─ Input: GPS coordinates (lat/long)
├─ Logic: Haversine distance to HQ
└─ Output: Zone = HQ (≤50km), EX_HQ (≤150km), OUTSTATION (>150km)

Layer 2: Entitlement Lookup
├─ Input: Designation, Zone, City Type
├─ Logic: Query cached policy rules
└─ Output: Daily allowance, fuel rate, lodging limits

Layer 3: Amount Caps
├─ Input: Expense amount, component type (daily/fuel/lodging)
├─ Logic: Compare against entitlement limits
└─ Output: Amount valid? Or validation error

Layer 4: Document Check
├─ Input: Required attachments (photos, invoices)
├─ Logic: Verify uploads exist + GST regex validation
└─ Output: All required docs uploaded?

Layer 5: Frequency Caps
├─ Input: Flat rate category, period (e.g., lunch once/month)
├─ Logic: Async API call to count previous submissions
└─ Output: Can claim again in this period?

Layer 6: Approval Routing
├─ Input: Total amount, flags (urgent, Sunday, meeting)
├─ Logic: Determine approver chain (Manager → COO → Director)
└─ Output: Approval workflow assignment
```

**Returns Rich ValidationResult:**
```dart
ValidationResult {
  isValid: bool,
  errors: Map<String, List<String>>, // Per-component errors
  warnings: List<String>,
  approvalChain: List<int>, // Role IDs in sequence
}
```

**Example Flow:**
```
User claims ₹500 lodging in Delhi (non-metro)
→ Layer 1: GPS 140km from HQ = OUTSTATION
→ Layer 2: Manager + OUTSTATION → ₹400/day limit
→ Layer 3: ₹500 > ₹400 FAIL
→ ValidationResult: { isValid: false, errors: { lodging: ['Exceeds ₹400 limit'] } }
```

---

### 4. **Responsive Design Pattern**

**Q: How does the app handle responsive UI for mobile, tablet, and web? Show an example.**

**A:**
The app uses a **mobile-first pattern** with conditional overrides:

```dart
// 1. Responsive Layout Wrapper
ResponsiveLayout(
  mobile: DashboardViewMobile(),    // < 600px
  tablet: DashboardViewTablet(),    // 600-1200px
  web: DashboardViewWeb(),          // > 1200px
)

// 2. WebShellPage conditionally applies sidebar
class WebShellPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    
    if (isMobile) {
      return Scaffold(body: child); // Full-screen content
    }
    
    return Row(
      children: [
        FuturisticSidebar(), // Fixed sidebar
        Expanded(child: child),
      ],
    );
  }
}

// 3. Responsive Grid Example (Dashboard Web)
GridView.builder(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: isWeb ? 4 : isTablet ? 2 : 1,
    childAspectRatio: isWeb ? 1.2 : 0.8,
  ),
  itemBuilder: (context, index) => StatCard(...),
)
```

**Key Breakpoints:**
- Mobile: < 600px (single column, full-width buttons)
- Tablet: 600-1200px (2-3 columns, sidebar hidden or collapsible)
- Web: > 1200px (4-column grid, persistent sidebar)

---

### 5. **Firebase Integration & Offline-First**

**Q: How does the app handle Firebase notifications and offline scenarios?**

**A:**
**Firebase Integration:**

```dart
// main.dart initialization
await Firebase.initializeApp();
FirebaseMessaging.instance.onMessage.listen((RemoteMessage message) {
  if (message.data['type'] == 'POLICY_UPDATE') {
    // Refresh policy cache on update notification
    await PolicyCacheService.instance.refreshPolicy();
  }
});
```

**Offline-First Architecture:**

1. **Hive Persistence**: Full policy JSON cached locally
   ```dart
   // On app startup
   final policy = await hiveBox.get('policy_cache');
   if (policy != null) {
     displayCachedPolicy(); // Works offline
   }
   ```

2. **Background Sync**: FCM message triggers refresh
   ```dart
   // When network available
   FirebaseMessaging.onBackgroundMessage((RemoteMessage message) {
     if (message.data['type'] == 'POLICY_UPDATE') {
       // Fetch latest policy from API
     }
   });
   ```

3. **API Service Fallback**:
   ```dart
   try {
     final policy = await apiService.fetchPolicy();
     await cacheService.save(policy);
   } catch (e) {
     // Network error - use cached version
     final cached = await cacheService.getPolicy();
     if (cached != null) return cached;
     throw 'No network and no cached policy';
   }
   ```

**Result**: App works offline with cached data, syncs when network available.

---

### 6. **Custom Widgets & Theme**

**Q: What custom widgets are built for this app? How is theming handled?**

**A:**
**Custom Widgets** (`lib/widgets/`):

| Widget | Purpose | Key Features |
|--------|---------|--------------|
| `CustomTextField` | Animated input field | Focus border animation, 50px height |
| `GradientButton` | Multi-color button | Gradient fill, press animation |
| `AppleSidebar` | Navigation sidebar | iOS-styled, role-aware menu items |
| `GlassCard` | Frosted glass effect | Blur background, transparency |
| `EntitlementCard` | Travel allowance display | Shows zone, daily rate, limits |
| `LoadingOverlay` | Full-screen loader | Blocks user interaction while loading |
| `FullscreenImageViewer` | Photo gallery | Zoom, swipe navigation |
| `NoInternetBanner` | Network status | Auto-hide when online |

**Theming** (`lib/core/theme/app_theme.dart`):

```dart
class AppTheme {
  static final ThemeData lightTheme = ThemeData(
    primaryColor: Color(0xFF2F6F73), // Teal
    fontFamily: '.SF Pro Text', // Apple system font
    cardTheme: CardTheme(
      elevation: 0, // Flat design
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      contentPadding: EdgeInsets.all(16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}
```

**Color Palette:**
- Primary: Teal (#2F6F73)
- Success: Green (#4CAF50)
- Error: Red (#F44336)
- Warning: Orange (#FF9800)
- Neutral: Gray (#757575)

---

### 7. **Complex Form Handling**

**Q: How are multi-step forms like "Add Expense" implemented? Show the architecture.**

**A:**
Multi-step forms use **StatefulWidget with step controllers**:

```dart
class AddExpensePage extends StatefulWidget {
  @override
  _AddExpensePageState createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  int currentStep = 0;
  late ExpenseFormController _controller;
  
  @override
  void initState() {
    _controller = ExpenseFormController(
      expenseCategories: widget.expenseCategories,
      policies: _policyCache,
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Stepper(
      currentStep: currentStep,
      onStepContinue: _validateAndContinue,
      onStepCancel: () => setState(() => currentStep--),
      steps: [
        Step(
          title: Text('Category'),
          content: CategorySelectionStep(controller: _controller),
        ),
        Step(
          title: Text('Amount & Date'),
          content: AmountDateStep(controller: _controller),
        ),
        Step(
          title: Text('Attachments'),
          content: AttachmentUploadStep(controller: _controller),
        ),
        Step(
          title: Text('Review'),
          content: ReviewStep(controller: _controller),
        ),
      ],
    );
  }
  
  Future<void> _validateAndContinue() async {
    // Validate current step
    final isValid = await _controller.validateStep(currentStep);
    
    if (isValid) {
      if (currentStep < 3) {
        setState(() => currentStep++);
      } else {
        // Submit form
        await _submitExpense();
      }
    } else {
      showErrorDialog('Please fill all required fields');
    }
  }
  
  Future<void> _submitExpense() async {
    final validationResult = await PolicyValidationService.instance
        .validateExpense(_controller.getExpenseData());
    
    if (validationResult.isValid) {
      await ApiService.instance.submitExpense(_controller.getExpenseData());
      Navigator.pop(context);
    } else {
      showValidationErrors(validationResult.errors);
    }
  }
}
```

**Key Pattern:**
- Each step maintains its own form state in `_controller`
- Validation happens before step transition
- `PolicyValidationService` validates on final submit
- Errors prevent progression to next step

---

### 8. **Image Upload & File Handling**

**Q: How are image uploads (odometer photos, receipts) handled in the app?**

**A:**
Images are managed via **image_picker** + **multer** on backend:

```dart
// Flutter: Image Selection
Future<void> _pickOdometerPhoto() async {
  final picker = ImagePicker();
  final file = await picker.pickImage(source: ImageSource.camera);
  
  if (file != null) {
    setState(() {
      _odometerImagePath = file.path;
      _odometerPreview = Image.file(File(file.path));
    });
  }
}

// Upload to Backend
Future<String> uploadOdometerPhoto(File imageFile) async {
  final request = MultipartRequest('POST', Uri.parse('$apiBase/upload/odometer'));
  
  request.files.add(
    MultipartFile.fromBytes(
      'photo',
      await imageFile.readAsBytes(),
      filename: 'odometer_${DateTime.now().millisecondsSinceEpoch}.jpg',
    ),
  );
  
  request.headers.addAll(getAuthHeaders());
  
  final response = await request.send();
  if (response.statusCode == 200) {
    final jsonResponse = jsonDecode(await response.stream.bytesToString());
    return jsonResponse['fileUrl']; // ✅ Server-side path
  }
  throw Exception('Upload failed');
}

// Preview Widget
GestureDetector(
  onTap: () => showFullscreenImageViewer(_odometerImagePath),
  child: _odometerPreview ?? PlaceholderImage(),
)
```

**Backend Flow:**
```javascript
// routes/expenses.js
app.post('/upload/odometer', authMiddleware, upload.single('photo'), (req, res) => {
  const fileName = `odometer_${Date.now()}_${req.file.originalname}`;
  const filePath = `/uploads/${fileName}`;
  
  // Move file to uploads/
  fs.renameSync(req.file.path, path.join(__dirname, '../../uploads', fileName));
  
  // Save reference in DB
  db.query('INSERT INTO expense_documents (path, type) VALUES ($1, $2)',
    [filePath, 'ODOMETER_PHOTO'], (err, result) => {
    res.json({ fileUrl: filePath });
  });
});
```

---

### 9. **Role-Based UI**

**Q: How does the app implement role-based access? Show an example.**

**A:**
Role-based UI uses **SharedPreferences + conditional rendering**:

```dart
class FuturisticSidebar extends StatefulWidget {
  @override
  _FuturisticSidebarState createState() => _FuturisticSidebarState();
}

class _FuturisticSidebarState extends State<FuturisticSidebar> {
  late int roleId;
  
  @override
  void initState() {
    _loadUserRole();
  }
  
  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      roleId = prefs.getInt('roleId') ?? 0;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        // All roles see dashboard
        _buildMenuItem('Dashboard', '/dashboard', Icons.dashboard),
        
        // Field agents (roles 8, 9, 11) see tour planning
        if ([8, 9, 11].contains(roleId))
          _buildMenuItem('Tour Plans', '/tour-plan', Icons.calendar_today),
        
        // Managers (roles 1, 2, 6, 18, 19) see approvals
        if ([1, 2, 6, 18, 19].contains(roleId))
          _buildMenuItem('Approvals', '/approvals', Icons.check_circle),
        
        // Only directors (role 3) see COO panel
        if (roleId == 3)
          _buildMenuItem('COO Approvals', '/coo-approvals', Icons.admin_panel_settings),
        
        // Super admin (role 1) sees settings
        if (roleId == 1)
          _buildMenuItem('Admin Settings', '/admin', Icons.settings),
      ],
    );
  }
  
  Widget _buildMenuItem(String label, String route, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: Colors.teal),
      title: Text(label),
      onTap: () => context.go(route),
    );
  }
}
```

**Role Mapping:**
- `1` = Super Admin (all access)
- `2` = Company Admin (company-level)
- `3` = Director/COO (approvals)
- `6` = RBE Manager (approvals)
- `8, 9, 11` = Field Agents (tour plans, expenses)
- `18, 19` = Regional Managers (approvals)

---

### 10. **Performance Optimization**

**Q: How is app performance optimized for large lists (100+ tour plans)?**

**A:**
Optimization techniques used:

```dart
// 1. Lazy Loading with ListView.builder
ListView.builder(
  itemCount: tourPlans.length,
  itemBuilder: (context, index) => TourPlanTile(tourPlans[index]),
  // Only builds visible tiles + buffer
)

// 2. Image Caching with cached_network_image
CachedNetworkImage(
  imageUrl: imageUrl,
  placeholder: (context, url) => ShimmerLoading(),
  cacheManager: CacheManager.instance,
)

// 3. In-memory Filtering (no re-query)
List<TourPlan> _filteredList = [];

void _filterByStatus(String status) {
  setState(() {
    _filteredList = _allTourPlans
        .where((plan) => plan.status == status)
        .toList();
  });
}

// 4. Pagination
int page = 1;
Future<void> _loadMore() async {
  final response = await ApiService.instance
      .getTourPlans(page: page, limit: 20);
  setState(() {
    _tourPlans.addAll(response.data);
    page++;
  });
}

// 5. const Constructors
class TourPlanTile extends StatelessWidget {
  const TourPlanTile(this.plan); // ✅ const reduces rebuilds
  final TourPlan plan;
}

// 6. Shimmer Loading Skeleton
Shimmer.fromColors(
  baseColor: Colors.grey[300]!,
  highlightColor: Colors.grey[100]!,
  child: Container(height: 80, color: Colors.white),
)
```

---

## BACKEND INTERVIEW QUESTIONS

### 1. **Architecture Overview**

**Q: Describe the backend architecture. Why use this modular structure?**

**A:**
The backend is a **modular Express.js REST API** with 43+ route modules:

```
backend/
├── src/
│   ├── app.js           # Entry point: middleware + route registration
│   ├── config/db.js     # PostgreSQL connection pool
│   ├── middleware/auth.js        # JWT token validation
│   ├── services/
│   │   ├── entitlementService.js      # T&E calculations
│   │   ├── notificationService.js     # Alert management
│   │   └── policyValidator.js         # 6-layer validation
│   └── routes/
│       ├── auth.js, users.js, profile.js
│       ├── tour-plans.js, expenses.js, tp-expenses.js
│       ├── approvals.js, entitlement.js, policy.js
│       └── ... 40+ more domain routes
├── migrations/  # 040+ schema migrations
├── migrations.js        # Migration runner
└── package.json
```

**Why Modular:**
1. **Scalability**: Each domain route in separate file (~50 lines each)
2. **Maintainability**: Feature-based organization (expenses, approvals, users)
3. **Reusability**: Services shared across routes
4. **Testing**: Easy to test individual routes/services
5. **Parallel Development**: Teams work on different domains simultaneously

---

### 2. **Authentication & JWT**

**Q: How does authentication work? Show the JWT flow.**

**A:**
```
Flow:
1. User Login → auth.js
   POST /api/auth/login { username, password }
   ↓
2. Validate Credentials
   bcryptjs.compare(password, user.password_hash)
   ↓
3. Generate JWT Token
   const token = jwt.sign(
     { userId: user.id, roleId: user.role_id, username: user.username },
     process.env.JWT_SECRET,
     { expiresIn: '7d' }
   )
   ↓
4. Return Token to Client
   { token, user: { id, username, roleId } }
   ↓
5. Client Stores Token
   SharedPreferences.setString('token', token)
   ↓
6. Subsequent Requests
   Authorization: Bearer eyJhbGc...
   ↓
7. Middleware Validates (auth.js)
   const token = req.headers.authorization.split(' ')[1]
   const decoded = jwt.verify(token, JWT_SECRET)
   req.user = decoded // { userId, roleId, username }
   next()
```

**Middleware Implementation:**
```javascript
// middleware/auth.js
const auth = (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({ error: 'Missing token' });
    }
    
    const token = authHeader.split(' ')[1];
    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    
    req.user = {
      userId: decoded.userId,
      roleId: decoded.roleId,
      username: decoded.username,
    };
    
    next();
  } catch (error) {
    res.status(401).json({ error: 'Invalid token' });
  }
};

module.exports = auth;
```

---

### 3. **Entitlement Service - Dynamic Calculations**

**Q: Explain the entitlement calculation logic. How does it determine allowances?**

**A:**
```javascript
// services/entitlementService.js
class EntitlementService {
  calculateEntitlements(designation, distance, cityType, flags) {
    // 1. Designation Hierarchy (4 tiers)
    const designationTier = {
      'Executive': 1,
      'Deputy': 2,
      'Manager': 3,
      'RM+': 4, // RM, Senior RM, ASM
    }[designation];
    
    // 2. Zone Classification
    let zone, distance_rate;
    if (distance <= 50) {
      zone = 'HQ';
      distance_rate = 0; // No fuel/lodging
    } else if (distance <= 150) {
      zone = 'EX_HQ';
      distance_rate = 6; // ₹6/km fuel
    } else {
      zone = 'OUTSTATION';
      distance_rate = 8; // ₹8/km fuel
    }
    
    // 3. Daily Allowance by Tier + City Type
    const dailyAllowance = {
      HQ: { Executive: 250, Deputy: 225, Manager: 200, 'RM+': 175 },
      EX_HQ: { Executive: 500, Deputy: 450, Manager: 400, 'RM+': 350 },
      OUTSTATION: {
        'Metro': { Executive: 600, Deputy: 550, Manager: 500, 'RM+': 450 },
        'Non-Metro': { Executive: 400, Deputy: 350, Manager: 300, 'RM+': 250 },
      },
    };
    
    let daily = zone === 'OUTSTATION'
      ? dailyAllowance[zone][cityType][designation]
      : dailyAllowance[zone][designation];
    
    // 4. Special Flags Override
    if (flags.includes('MEETING')) {
      daily += 100; // Extra ₹100 for meetings
    }
    if (flags.includes('TEAM_ENGAGEMENT')) {
      daily = Math.max(daily, 800); // Minimum ₹800
    }
    
    // 5. Lodging Limits
    const lodgingLimit = zone === 'HQ' ? 0 : (zone === 'EX_HQ' ? 800 : 1200);
    
    // 6. Return Object
    return {
      zone,
      daily_allowance: daily,
      fuel_rate: distance_rate,
      lodging_limit: lodgingLimit,
      boarding_limit: 300,
      approvalChain: [6, 3, 1], // Manager → Director → CEO
    };
  }
}
```

**Example Calculations:**
```
Manager, 120km, non-metro city, NO FLAGS
→ Zone = EX_HQ, Daily = ₹400, Fuel = ₹6/km
→ Trip allowance = ₹400 + (120km × ₹6) = ₹1120

Executive, 200km, metro city, MEETING flag
→ Zone = OUTSTATION, City = Metro, Daily = ₹600 + ₹100 = ₹700
→ Lodging = ₹1200/night, Fuel = ₹8/km
```

---

### 4. **Two-Level Approval Workflow**

**Q: How does the approval system work? Explain Manager → COO → Director flow.**

**A:**
```
Expense Submission
    ↓
1️⃣ MANAGER APPROVAL
   ├─ Route: GET /api/approvals/pending
   ├─ Filter: expenses for agents under manager
   ├─ SLA: 48 hours for regular, 12 hours for Sunday claims
   ├─ Approver checks:
   │  ├─ Amount within entitlement?
   │  ├─ All docs attached?
   │  └─ Frequency rules (flat rate once/month)?
   └─ Action: Approve → APPROVED or Reject → REJECTED
    ↓
IF Approved & Amount > Threshold:
    ↓
2️⃣ COO APPROVAL
   ├─ Route: POST /api/approvals/coo-pending
   ├─ Auto-routed if:
   │  ├─ Urgent air tickets (>₹50k)
   │  ├─ Sunday travel (>₹10k)
   │  ├─ Team engagement (>₹5k)
   │  └─ >2 urgent requests/90 days (risk flag)
   ├─ Risk Score Calculation:
   │  ├─ Employee has >2 urgent air requests/90d? +20pts
   │  ├─ Employee has >3 Sunday claims/30d? +15pts
   │  └─ Employee has >1 late submission/180d? +10pts
   ├─ COO reviews & decides: Approve/Reject/Send Back
   └─ Notification: notify_coo_approved or notify_coo_rejected
    ↓
3️⃣ DIRECTOR REVIEW (optional)
   ├─ For rejected COO claims
   └─ Final approval authority
```

**API Implementation:**
```javascript
// routes/approvals.js

// GET Manager Pending Approvals
app.get('/approvals/pending', auth, async (req, res) => {
  const { roleId, userId } = req.user;
  
  // Only managers can approve
  if (![1, 2, 3, 6, 18, 19].includes(roleId)) {
    return res.status(403).json({ error: 'Not authorized' });
  }
  
  // Find agents under this manager
  const managerAgents = await db.query(
    'SELECT id FROM users WHERE manager_id = $1', [userId]
  );
  
  // Get pending expenses for these agents
  const pending = await db.query(
    'SELECT * FROM tp_expenses WHERE agent_id = ANY($1) AND status = $2 ORDER BY created_at',
    [managerAgents.rows.map(a => a.id), 'SUBMITTED']
  );
  
  res.json({ expenses: pending.rows, count: pending.rows.length });
});

// POST Manager Approval Decision
app.post('/approvals/:id/approve', auth, async (req, res) => {
  const { id } = req.params;
  const { approved, comments } = req.body;
  
  const client = await db.connect();
  try {
    await client.query('BEGIN');
    
    const expense = await client.query(
      'SELECT * FROM tp_expenses WHERE id = $1', [id]
    );
    
    if (approved) {
      // Check if needs COO approval
      const needsCooApproval = expense.rows[0].amount > 50000 
        || expense.rows[0].is_urgent
        || hasRiskFlags(expense.rows[0].agent_id);
      
      const newStatus = needsCooApproval ? 'PENDING_COO' : 'APPROVED';
      
      await client.query(
        'UPDATE tp_expenses SET status = $1, approved_by = $2, comments = $3 WHERE id = $4',
        [newStatus, req.user.userId, comments, id]
      );
      
      if (needsCooApproval) {
        // Create COO notification
        await client.query(
          'INSERT INTO notifications (user_id, type, title, message) VALUES ($1, $2, $3, $4)',
          [3, 'COO_APPROVAL_NEEDED', 'New Expense for COO Approval', `Amount: ₹${expense.rows[0].amount}`]
        );
      }
    } else {
      await client.query(
        'UPDATE tp_expenses SET status = $1, rejected_by = $2, rejection_reason = $3 WHERE id = $4',
        ['REJECTED', req.user.userId, comments, id]
      );
    }
    
    await client.query('COMMIT');
    res.json({ success: true, newStatus });
  } catch (error) {
    await client.query('ROLLBACK');
    res.status(500).json({ error: error.message });
  }
});

// GET COO Pending Approvals
app.get('/approvals/coo-pending', auth, async (req, res) => {
  const { roleId } = req.user;
  
  // Only COO (role 3) can approve
  if (roleId !== 3) {
    return res.status(403).json({ error: 'COO only' });
  }
  
  const pending = await db.query(
    'SELECT * FROM tp_expenses WHERE status = $1 ORDER BY priority DESC, created_at',
    ['PENDING_COO']
  );
  
  res.json({ expenses: pending.rows });
});
```

---

### 5. **Policy Validation Service - Validator Patterns**

**Q: Show the 6-layer validation pipeline. How are validations stacked?**

**A:**
```javascript
// services/policyValidator.js
class PolicyValidator {
  async validate(expense, policies, previousSubmissions) {
    const errors = {};
    const warnings = [];
    
    // Layer 1: Zone Classification
    const zone = this.classifyZone(expense.distance);
    
    // Layer 2: Entitlement Lookup
    const entitlements = entitlementService.calculateEntitlements(
      expense.designation,
      expense.distance,
      expense.cityType,
      expense.flags
    );
    
    // Layer 3: Amount Caps
    if (expense.daily_allowance > entitlements.daily_allowance) {
      errors.daily_allowance = [`Max ₹${entitlements.daily_allowance}`];
    }
    
    if (expense.lodging > entitlements.lodging_limit) {
      errors.lodging = [`Max ₹${entitlements.lodging_limit}`];
    }
    
    // Layer 4: Document Checks
    if (zone !== 'HQ' && !expense.odometer_photo_url) {
      errors.documents = ['Odometer photo required for outstation'];
    }
    
    if (expense.gst_amount && !this.validateGstNumber(expense.gst_number)) {
      errors.gst = ['Invalid GST format'];
    }
    
    // Layer 5: Frequency Caps
    const monthlyFlats = await this.countFlatsThisMonth(
      expense.agent_id, 
      expense.category
    );
    
    if (expense.is_flat_rate && monthlyFlats >= 1) {
      warnings.push('Flat rate already claimed this month');
    }
    
    // Layer 6: Approval Routing
    const approvalChain = this.calculateApprovalChain(
      entitlements,
      expense.amount,
      monthlyFlats
    );
    
    return {
      isValid: Object.keys(errors).length === 0,
      errors,
      warnings,
      zone,
      entitlements,
      approvalChain,
      validationMetadata: {
        validatedAt: new Date(),
        validator: 'PolicyValidator_v2.1',
      },
    };
  }
  
  classifyZone(distanceKm) {
    if (distanceKm <= 50) return 'HQ';
    if (distanceKm <= 150) return 'EX_HQ';
    return 'OUTSTATION';
  }
  
  validateGstNumber(gst) {
    // India GST: 15 alphanumeric
    const gstRegex = /^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$/;
    return gstRegex.test(gst);
  }
  
  calculateApprovalChain(entitlements, amount, frequency) {
    const chain = [6]; // Start with RBE
    
    if (amount > 50000) chain.push(3); // Add COO
    if (frequency > 2) chain.push(1); // Add CEO for high frequency
    
    return chain;
  }
}
```

---

### 6. **PostgreSQL & Migrations**

**Q: How are database migrations structured? Show an example migration.**

**A:**
**Migration Structure:**
```
migrations/
├── 025_te_policy.sql          # Travel & Expense Policy tables
├── 026_work_location_mapping.sql
├── 027_tp_expenses_outstation.sql
└── ...
```

**Example Migration (025_te_policy.sql):**
```sql
-- Create policy_versions table
CREATE TABLE IF NOT EXISTS policy_versions (
  id SERIAL PRIMARY KEY,
  version_number VARCHAR(50) NOT NULL UNIQUE,
  created_by INT NOT NULL REFERENCES users(id),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  activation_date TIMESTAMP,
  status VARCHAR(20) DEFAULT 'DRAFT', -- DRAFT, ACTIVE, ARCHIVED
  policy_data JSONB NOT NULL, -- Full policy rules as JSON
  audit_log JSONB, -- Track changes
  FOREIGN KEY (created_by) REFERENCES users(id)
);

-- Create policy indexes for fast lookup
CREATE INDEX idx_policy_active ON policy_versions(status, activation_date);
CREATE INDEX idx_policy_version ON policy_versions(version_number);

-- Create entitlement lookup table (denormalized for speed)
CREATE TABLE IF NOT EXISTS policy_entitlements (
  id SERIAL PRIMARY KEY,
  policy_version_id INT REFERENCES policy_versions(id),
  designation VARCHAR(100),
  zone VARCHAR(50), -- HQ, EX_HQ, OUTSTATION
  city_type VARCHAR(50), -- METRO, NON_METRO
  daily_allowance DECIMAL(10, 2),
  fuel_rate DECIMAL(5, 2),
  lodging_limit DECIMAL(10, 2),
  boarding_limit DECIMAL(10, 2),
  UNIQUE(policy_version_id, designation, zone, city_type)
);

-- Track policy audit changes
CREATE TABLE IF NOT EXISTS policy_exceptions_log (
  id SERIAL PRIMARY KEY,
  employee_id INT REFERENCES users(id),
  exception_type VARCHAR(50), -- OVERRIDE, WAIVER
  reason TEXT,
  approved_by INT REFERENCES users(id),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

**Migration Runner (migrations.js):**
```javascript
const fs = require('fs');
const path = require('path');
const { Pool } = require('pg');

async function runMigrations() {
  const migrationDir = path.join(__dirname, './migrations');
  const files = fs.readdirSync(migrationDir)
    .filter(f => f.endsWith('.sql'))
    .sort();
  
  const pool = new Pool(getDatabaseConfig());
  
  for (const file of files) {
    const sql = fs.readFileSync(path.join(migrationDir, file), 'utf-8');
    
    try {
      await pool.query(sql);
      console.log(`✓ ${file}`);
    } catch (error) {
      console.error(`✗ ${file}: ${error.message}`);
    }
  }
  
  await pool.end();
}

runMigrations();
```

---

### 7. **Database Connection Pooling**

**Q: How is database connection pooling configured?**

**A:**
```javascript
// src/config/db.js
const { Pool } = require('pg');

const pool = new Pool({
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD,
  host: process.env.DB_HOST || 'localhost',
  port: process.env.DB_PORT || 5432,
  database: process.env.DB_NAME || 'plasmagen',
  max: 20, // Max connections
  idleTimeoutMillis: 30000, // Close idle after 30s
  connectionTimeoutMillis: 2000, // Fail if can't acquire in 2s
});

pool.on('error', (err) => {
  console.error('Unexpected error on idle client', err);
});

module.exports = pool;

// Usage in routes
const db = require('../config/db');

app.get('/api/tour-plans', async (req, res) => {
  try {
    const result = await db.query('SELECT * FROM tour_plans LIMIT 10');
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// For transactions
app.post('/api/expenses', async (req, res) => {
  const client = await db.connect(); // Get connection from pool
  try {
    await client.query('BEGIN');
    
    // Multiple queries in transaction
    await client.query('INSERT INTO expenses ...', [...]);
    await client.query('UPDATE budget ...', [...]);
    
    await client.query('COMMIT');
    res.json({ success: true });
  } catch (error) {
    await client.query('ROLLBACK');
    res.status(500).json({ error: error.message });
  } finally {
    client.release(); // Return connection to pool
  }
});
```

---

### 8. **Error Handling & Status Codes**

**Q: How are errors handled in the API? What status codes are used?**

**A:**
```javascript
// Error Handling Strategy
const errorHandler = (error, req, res, next) => {
  console.error('[Error]', error.message, error.stack);
  
  // Known Error Types
  if (error.code === '23505') { // Unique constraint violation
    return res.status(409).json({ 
      error: 'Duplicate entry',
      field: error.detail.match(/\((.*?)\)/)?.[1]
    });
  }
  
  if (error.code === '23503') { // Foreign key violation
    return res.status(400).json({
      error: 'Invalid reference',
      detail: error.detail
    });
  }
  
  if (error instanceof ValidationError) {
    return res.status(422).json({
      error: 'Validation failed',
      details: error.details
    });
  }
  
  if (error.name === 'UnauthorizedError') {
    return res.status(401).json({ error: 'Unauthorized' });
  }
  
  // Generic error
  res.status(500).json({
    error: 'Internal server error',
    id: Date.now() // For logging
  });
};

// Route-Level Error Handling
app.post('/api/expenses', auth, async (req, res) => {
  try {
    // Validation
    if (!req.body.amount || req.body.amount <= 0) {
      return res.status(400).json({ error: 'Invalid amount' });
    }
    
    // Authorization
    if (req.body.agent_id !== req.user.userId && req.user.roleId !== 1) {
      return res.status(403).json({ error: 'Cannot modify other user expense' });
    }
    
    // Process
    const result = await db.query('INSERT INTO expenses ...', [...]);
    
    // Success
    res.status(201).json({ id: result.rows[0].id, message: 'Created' });
    
  } catch (error) {
    if (error.code === 'VALIDATION_ERROR') {
      res.status(422).json({ error: error.message });
    } else {
      res.status(500).json({ error: 'Failed to create expense' });
    }
  }
});

// HTTP Status Codes Used
200  // OK - Successful GET/POST
201  // Created - Successful resource creation
204  // No Content - Successful DELETE
400  // Bad Request - Invalid input validation
401  // Unauthorized - Missing/invalid token
403  // Forbidden - Authorized but not permitted
404  // Not Found - Resource doesn't exist
409  // Conflict - Duplicate unique constraint
422  // Unprocessable Entity - Semantic validation error
500  // Internal Server Error - Unexpected server error
```

---

### 9. **File Upload with Multer**

**Q: How are file uploads (odometer photos, receipts) handled?**

**A:**
```javascript
// Middleware setup
const multer = require('multer');
const path = require('path');

// Configure storage
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    const uploadDir = path.join(__dirname, '../../uploads');
    cb(null, uploadDir);
  },
  filename: (req, file, cb) => {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    const ext = path.extname(file.originalname);
    cb(null, `${req.user.userId}-${uniqueSuffix}${ext}`);
  }
});

// File filter
const fileFilter = (req, file, cb) => {
  const allowedTypes = ['image/jpeg', 'image/png', 'application/pdf'];
  if (allowedTypes.includes(file.mimetype)) {
    cb(null, true);
  } else {
    cb(new Error('Invalid file type'), false);
  }
};

const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: 5 * 1024 * 1024 } // 5MB max
});

// Route: Upload odometer photo
app.post('/api/expenses/:id/upload-odometer', auth, upload.single('photo'), 
  async (req, res) => {
    try {
      if (!req.file) {
        return res.status(400).json({ error: 'No file uploaded' });
      }
      
      // Save reference in database
      const filePath = `/uploads/${req.file.filename}`;
      
      await db.query(
        'UPDATE tp_expenses SET odometer_photo_url = $1 WHERE id = $2 AND agent_id = $3',
        [filePath, req.params.id, req.user.userId]
      );
      
      res.json({
        fileUrl: filePath,
        fileName: req.file.originalname,
        size: req.file.size
      });
      
    } catch (error) {
      res.status(500).json({ error: 'Upload failed' });
    }
  }
);

// Serve uploaded files
app.use('/uploads', express.static(path.join(__dirname, '../../uploads')));
```

---

### 10. **CORS & Security**

**Q: How is CORS configured? What security measures are in place?**

**A:**
```javascript
// CORS Configuration
const cors = require('cors');

app.use(cors({
  origin: [
    'http://localhost:3000',
    'http://localhost:3001',
    'https://app.plasmagen.com', // Production
    'https://staging.plasmagen.com',
  ],
  methods: ['GET', 'POST', 'PUT', 'DELETE'],
  allowedHeaders: ['Content-Type', 'Authorization'],
  credentials: true, // Allow cookies
  maxAge: 3600, // Cache preflight 1 hour
}));

// Security Headers
app.use((req, res, next) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('X-XSS-Protection', '1; mode=block');
  res.setHeader('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
  next();
});

// Rate Limiting (Prevent brute force)
const rateLimit = require('express-rate-limit');

const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 5, // 5 attempts
  message: 'Too many login attempts. Try again later.',
});

app.post('/api/auth/login', loginLimiter, (req, res) => {
  // Login logic
});

// Input Validation (Prevent SQL injection)
const { body, validationResult } = require('express-validator');

app.post('/api/expenses', auth, [
  body('amount').isFloat({ min: 0 }).escape(),
  body('category').trim().escape(),
  body('description').trim().escape().isLength({ max: 500 }),
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    return res.status(422).json({ errors: errors.array() });
  }
  
  // Process validated data
});

// JWT Secret (Should be strong)
// .env: JWT_SECRET=your-very-long-random-string-min-32-chars

// Password Hashing
const bcrypt = require('bcryptjs');

app.post('/api/auth/register', async (req, res) => {
  const { password } = req.body;
  const hashedPassword = await bcrypt.hash(password, 10); // 10 salt rounds
  
  await db.query(
    'INSERT INTO users (username, password_hash) VALUES ($1, $2)',
    [req.body.username, hashedPassword]
  );
});
```

---

## KEY INTEGRATION SCENARIOS

### **Scenario 1: User Submits Expense**

```
FLUTTER APP
1. User fills expense form (category, amount, date, attachments)
2. PolicyValidationService validates (6 layers)
3. ✓ Valid → User taps "Submit"
4. ✗ Invalid → Show errors, prevent submission

         ↓ HTTP POST /api/expenses

BACKEND
5. auth middleware validates JWT token
6. Insert expense into tp_expenses table
7. Determine if needs Manager/COO approval
8. Create approval record
9. Send notification to manager

         ← Response: { id, status: 'SUBMITTED' }

FLUTTER APP
10. Refresh expenses list
11. Show success toast: "Expense submitted for approval"
```

---

### **Scenario 2: Manager Approves Expense**

```
BACKEND
1. Manager checks pending approvals
   GET /api/approvals/pending
   ← Returns: expenses awaiting manager review

2. Manager reviews & approves
   POST /api/approvals/:id/approve { approved: true }
   
3. Backend checks if COO approval needed
   ├─ if amount > ₹50k → status = 'PENDING_COO'
   ├─ if high frequency → status = 'PENDING_COO'
   └─ else → status = 'APPROVED'

4. Create COO notification if needed
5. Email manager confirmation

         ← Response: { success: true, newStatus }

FLUTTER APP (Manager's Device)
6. Approvals list refreshed
7. Approved expense moves out of pending
8. Toast: "Expense approved, awaiting COO review" (if needed)
```

---

### **Scenario 3: Policy Update Rollout**

```
ADMIN BACKEND
1. Create new policy version
   POST /api/policy/create-version
   
2. Specify effective date
3. Save policy JSON blob
4. Mark as ACTIVE

         ↓ Trigger FCM message to all users

BACKEND
5. Send Firebase Cloud Message
   { type: 'POLICY_UPDATE', version: 'v2.1', effectiveDate: '2026-07-01' }

FLUTTER APP (All User Devices)
6. FCM handler receives message
7. Trigger PolicyCacheService.refreshPolicy()
8. Fetch new policy from /api/policy/active
9. Update Hive cache
10. Show toast: "Policies updated"

NEXT USER ACTION
11. Next expense validated against new policy
```

---

## SUGGESTED RESUME HIGHLIGHTS

**For Flutter UI:**
- GoRouter-based navigation with 60+ routes & auth redirect
- 6-layer policy validation pipeline (zone, entitlement, amounts, documents, frequency, approvals)
- Responsive mobile-first design (mobile/tablet/web) with conditional layouts
- Complex multi-step forms (Add Expense, Tour Planning) with step validation
- Firebase FCM integration for real-time policy updates & offline-first Hive caching
- Custom widgets (PolicyCard, EntitlementDisplay, LoadingOverlay, GlassCard)
- Role-based UI rendering (8 roles with conditional menu items)
- Image uploads with multer backend integration & preview widgets

**For Backend:**
- Express.js REST API with 43+ route modules & clean separation of concerns
- JWT authentication with role-based access control (8 roles)
- Dynamic entitlement calculation service (4-tier designations × 3 zones × city types)
- Two-level approval workflow (Manager → COO → Director) with risk scoring
- PostgreSQL connection pooling, migrations, transactional writes
- Multer file upload handling (photos, documents) with validation
- CORS security, input validation, rate limiting, password hashing
- Notification service for approval workflows & alerts
- Complex business logic: GST validation, frequency caps, approval routing
