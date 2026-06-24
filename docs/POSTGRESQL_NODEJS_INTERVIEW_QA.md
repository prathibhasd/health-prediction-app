# PostgreSQL & Node.js API Integration — Interview Q&A
## Based on PlasmaGen 2026 Project

> Questions and answers derived from real patterns in `backend/` and `database/`.

---

## Part A — PostgreSQL (as used in this project)

---

### Q1. How do you connect Node.js to PostgreSQL in this project?

**Answer:** Using the `pg` package with a **connection pool** (`Pool`), not a single client.

```javascript
// backend/src/config/db.js
const { Pool, types } = require('pg');

const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  port: process.env.DB_PORT || 5432,
  database: process.env.DB_NAME || 'plasmagen_2026',
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD || 'postgres',
});

module.exports = pool;
```

**Why pool?** Reuses connections across many API requests instead of opening/closing per query — better performance under load.

**Interview follow-up:** *What happens if the pool runs out of connections?*  
PostgreSQL has a `max_connections` limit; `pg` Pool has a default `max` of 10. Extra requests wait in queue until a connection is released via `client.release()`.

---

### Q2. Why does the project customize the DATE type parser?

**Answer:** PostgreSQL `DATE` columns are returned as JavaScript `Date` objects by default. In IST timezone, `2026-03-23` can become `2026-03-22T18:30:00.000Z` — off by one day in the UI.

```javascript
types.setTypeParser(1082, val => val); // OID 1082 = DATE → plain 'YYYY-MM-DD' string
```

**Real impact:** Tour plans, DCR submission dates, and expense dates display correctly without timezone bugs.

---

### Q3. What are parameterized queries and why are they used everywhere?

**Answer:** Values are passed separately from SQL using `$1`, `$2`, etc. — prevents **SQL injection**.

```javascript
// backend/src/routes/auth.js
const result = await pool.query(
  'SELECT * FROM users WHERE username = $1 AND is_active = true',
  [username.trim().toLowerCase()]
);
```

**Never do this:**
```javascript
pool.query(`SELECT * FROM users WHERE username = '${username}'`); // UNSAFE
```

**Interview tip:** Mention that `pg` automatically escapes parameters; user input never becomes part of the SQL string.

---

### Q4. Explain JOIN usage in the expenses API.

**Answer:** Expenses store `category_id` as a foreign key. Display needs category name, icon, and color — so queries JOIN `expense_categories`:

```sql
SELECT e.*, c.name AS category_name, c.icon AS category_icon, c.color AS category_color
FROM expenses e
JOIN expense_categories c ON c.id = e.category_id
WHERE e.id = $1
```

**LEFT JOIN** is used when the related row may not exist:

```sql
FROM expenses e
JOIN expense_categories c ON c.id = e.category_id
LEFT JOIN tour_plans tp ON tp.id = e.tour_plan_id
```

| Join Type | When to use |
|-----------|-------------|
| `INNER JOIN` | Only rows with a match in both tables |
| `LEFT JOIN` | Keep all rows from left table even if right has no match |

---

### Q5. What is `RETURNING` and where is it used?

**Answer:** PostgreSQL lets you get inserted/updated row data in the same statement — avoids a second SELECT.

```javascript
const ins = await client.query(
  `INSERT INTO expenses (tour_plan_id, user_id, category_id, amount, ...)
   VALUES ($1, $2, $3, $4, ...)
   RETURNING id`,
  [tpId, req.user.userId, categoryId, amountNum, ...]
);
const newId = ins.rows[0].id;
```

Also used on UPDATE:
```sql
UPDATE expenses SET status = 'approved', updated_at = NOW()
WHERE id = $1 RETURNING id, status
```

---

### Q6. How are database transactions implemented for batch expense save?

**Answer:** Multiple expense rows + document rows must succeed or fail together. The project uses an explicit transaction:

```javascript
const client = await pool.connect();
try {
  await client.query('BEGIN');

  for (const row of parsedItems) {
    const ins = await client.query(`INSERT INTO expenses ... RETURNING id`, [...]);
    ids.push(ins.rows[0].id);
  }

  for (const expenseId of ids) {
    await client.query(
      'INSERT INTO expense_documents (expense_id, file_url, file_name) VALUES ($1, $2, $3)',
      [expenseId, rel, fileName]
    );
  }

  await client.query('COMMIT');
} catch (err) {
  await client.query('ROLLBACK');
  unlinkUploadedFiles(uploaded); // cleanup disk files too
} finally {
  client.release(); // ALWAYS release back to pool
}
```

**Key points for interview:**
- Use `pool.connect()` for transactions (not `pool.query` directly)
- `BEGIN` → queries → `COMMIT` or `ROLLBACK`
- `finally { client.release() }` is mandatory

---

### Q7. What is UPSERT and how is it used for attendance check-in?

**Answer:** `INSERT ... ON CONFLICT DO UPDATE` — insert if new, update if duplicate key exists.

```sql
INSERT INTO agent_attendance
  (user_id, attendance_date, checked_in_at, checkin_lat, ...)
VALUES
  ($1, CURRENT_DATE, NOW(), $2, ...)
ON CONFLICT (user_id, attendance_date) DO UPDATE
  SET checked_in_at   = NOW(),
      checkin_lat     = EXCLUDED.checkin_lat,
      checkin_lng     = EXCLUDED.checkin_lng,
      ...
RETURNING *
```

**Requires:** A `UNIQUE` constraint on `(user_id, attendance_date)`.

**`EXCLUDED`** refers to the row that would have been inserted — standard PostgreSQL UPSERT syntax.

---

### Q8. Explain foreign keys and ON DELETE behaviors in this schema.

**Answer:**

| Behavior | Example in project | Meaning |
|----------|-------------------|---------|
| `ON DELETE CASCADE` | `dcr_visits.dcr_submission_id → dcr_submissions` | Delete child rows when parent is deleted |
| `ON DELETE SET NULL` | `dcr_submissions.tour_plan_id → tour_plans` | Set FK to NULL if tour plan deleted |
| `ON DELETE CASCADE` | `expense_documents.expense_id → expenses` | Receipts deleted with expense |

```sql
-- migration 007_dcr_approvals.sql
dcr_submission_id INTEGER NOT NULL REFERENCES dcr_submissions(id) ON DELETE CASCADE

-- migration 020_expense_documents.sql
expense_id INTEGER NOT NULL REFERENCES expenses(id) ON DELETE CASCADE
```

**Interview question:** *CASCADE vs SET NULL?*  
CASCADE removes dependent data. SET NULL preserves child row but breaks the link — used when the reference is optional.

---

### Q9. What are CHECK constraints and how are they used?

**Answer:** Enforce valid enum-like values at the database level:

```sql
status VARCHAR(20) NOT NULL DEFAULT 'pending'
  CHECK (status IN ('pending', 'approved', 'rejected'))

manager_status VARCHAR(20) NOT NULL DEFAULT 'pending'
  CHECK (manager_status IN ('pending', 'approved', 'rejected'))
```

**Why both app + DB validation?** App gives fast user feedback; DB is the last line of defense even if API is bypassed.

---

### Q10. Why are indexes created in migrations?

**Answer:** Speed up queries on frequently filtered/joined columns:

```sql
CREATE INDEX IF NOT EXISTS idx_dcr_agent      ON dcr_submissions(agent_id);
CREATE INDEX IF NOT EXISTS idx_dcr_manager    ON dcr_submissions(manager_id);
CREATE INDEX IF NOT EXISTS idx_expense_documents_expense ON expense_documents(expense_id);
CREATE INDEX IF NOT EXISTS idx_user_loc_user_date ON user_locations (user_id, captured_at);
```

**Interview follow-up:** *When NOT to index?*  
Small tables, rarely queried columns, or columns with very low cardinality (e.g. boolean) — indexes add write overhead.

---

### Q11. How does the project handle schema changes over time?

**Answer:** Numbered SQL migration files in `database/migrations/`:

```
005_...sql, 007_dcr_approvals.sql, 016_dcr_and_visit_enhancements.sql, 020_expense_documents.sql
```

Patterns used:
- `CREATE TABLE IF NOT EXISTS`
- `ALTER TABLE ... ADD COLUMN IF NOT EXISTS`
- `CREATE INDEX IF NOT EXISTS`
- Back-fill: `UPDATE dcr_submissions SET visit_date = submission_date WHERE visit_date IS NULL`
- Idempotent inserts: `INSERT ... ON CONFLICT (id) DO UPDATE`

**Interview tip:** Mention migrations are run manually (not Flyway/Liquibase) — production should track which migrations have been applied.

---

### Q12. Explain parent-child table design for DCR.

**Answer:**

```
dcr_submissions (parent)
    ├── dcr_visits (line items — one per facility visited)
    └── dcr_documents (attachments)
```

- Parent holds workflow state (`status`, `manager_status`, `ca_status`)
- Children use `dcr_submission_id` FK with `ON DELETE CASCADE`
- Normalized design: one submission, many visit rows

**Query pattern:** Fetch submission, then `SELECT * FROM dcr_visits WHERE dcr_submission_id = $1`

---

### Q13. How are dates and timestamps used?

**Answer:**

| Type | Usage | Example |
|------|-------|---------|
| `DATE` | Calendar day only | `submission_date`, `expense_date`, `attendance_date` |
| `TIMESTAMPTZ` | Exact moment with timezone | `created_at`, `checked_in_at`, `approved_at` |
| `TIME` | Time of day | `visit_time` in `dcr_visits` |

**SQL functions used:**
- `CURRENT_DATE` — today's date
- `NOW()` — current timestamp
- `DATE_TRUNC('month', created_at)` — group by month (dashboard trends)
- `NOW() - INTERVAL '1 month'` — previous month comparison

---

### Q14. How does DCR approval update multiple tables?

**Answer:** When a manager approves a DCR, two tables are updated to keep UI in sync:

```javascript
// 1. Update submission
await pool.query(
  `UPDATE dcr_submissions SET status = 'approved', approved_at = NOW(), reviewed_by = $1 WHERE id = $2`,
  [reviewer, id]
);

// 2. Sync back to daily visit reports (field agent screen)
await pool.query(
  `UPDATE daily_visit_reports
   SET dcr_status = 'approved', updated_at = NOW()
   WHERE user_id = $1 AND DATE(report_date) = $2`,
  [agentId, submissionDate]
);
```

**Interview point:** Denormalized `dcr_status` on `daily_visit_reports` avoids expensive JOINs on the agent's daily list screen.

---

### Q15. What PostgreSQL aggregate queries are used on the dashboard?

**Answer:**

```javascript
const results = await Promise.all([
  pool.query('SELECT COUNT(*) FROM blood_banks'),
  pool.query(`SELECT COUNT(*) FROM tour_plans WHERE status != 'cancelled'`),
  pool.query(`
    SELECT COUNT(*) FROM dcr_submissions
    WHERE DATE_TRUNC('month', created_at) = DATE_TRUNC('month', NOW() - INTERVAL '1 month')
  `),
]);
```

`COUNT(*)`, filtering with `WHERE`, and `DATE_TRUNC` for monthly trends.

---

## Part B — Node.js / Express API Integration

---

### Q16. How is the Express app structured?

**Answer:** Modular route files mounted in `app.js`:

```javascript
const app = express();
app.use(cors({ origin: '*' }));
app.use(express.json());
app.use('/uploads', express.static(path.join(__dirname, '../uploads')));

app.use('/api/auth',          require('./routes/auth'));
app.use('/api/expenses',      require('./routes/expenses'));
app.use('/api/dcr-approvals', require('./routes/dcrApprovals'));
app.use('/api/dashboard', authenticate, require('./routes/dashboard'));

app.get('/api/health', (req, res) => res.json({ status: 'ok' }));
app.use((req, res) => res.status(404).json({ success: false, error: 'Route not found' }));
```

**Pattern:** One router file per domain (`expenses.js`, `tourPlans.js`, `auth.js`).

---

### Q17. How does JWT authentication work end-to-end?

**Answer:**

**Login (issue token):**
```javascript
const valid = await bcrypt.compare(password, user.password_hash);
const token = jwt.sign(
  { userId: user.id, roleId: user.role_id, username: user.username },
  process.env.JWT_SECRET,
  { expiresIn: '30d' }
);
res.json({ success: true, data: { token, user: { ... } } });
```

**Protected routes (verify token):**
```javascript
// middleware/auth.js
const token = authHeader.split(' ')[1];
req.user = jwt.verify(token, process.env.JWT_SECRET);
next();
```

**Flutter client:** Sends `Authorization: Bearer <token>` on every API call.

**Flow:**
```
Login → JWT stored → Each request: Bearer header → middleware verifies → req.user available in route
```

---

### Q18. Where is auth middleware applied — route level vs app level?

**Answer:** Both patterns exist in this project:

```javascript
// Pattern 1: Per-route in app.js
app.use('/api/dashboard', authenticate, require('./routes/dashboard'));

// Pattern 2: Inside router file
router.use(authenticate); // all routes in this file are protected
```

**Public routes:** `/api/auth/login`, `/api/health`  
**Protected routes:** `/api/expenses`, `/api/profile`, `/api/attendance`

---

### Q19. What is the standard API response format?

**Answer:**

```javascript
// Success
res.json({ success: true, data: { ... }, message: 'Expense added successfully' });

// Error
res.status(400).json({ success: false, error: 'Username and password required' });
res.status(401).json({ success: false, error: 'Invalid credentials' });
res.status(404).json({ success: false, error: 'DCR not found' });
res.status(409).json({ success: false, error: 'Already checked in today' });
res.status(500).json({ success: false, error: 'Server error' });
```

Flutter `ApiService` checks HTTP status + optional `success` field.

---

### Q20. Which HTTP status codes does the project use and why?

| Code | When | Example |
|------|------|---------|
| `200` | Success (GET, PUT, PATCH) | Fetch expenses list |
| `201` | Resource created | Check-in, new expense |
| `400` | Bad request / validation | Missing `tourPlanId` |
| `401` | Not authenticated | Invalid login, no token |
| `403` | Forbidden (wrong role) | Agent trying to approve DCR |
| `404` | Not found | DCR id doesn't exist |
| `409` | Conflict | Already checked in today |
| `500` | Server/DB error | Caught in catch block |

---

### Q21. How are file uploads handled with Multer?

**Answer:**

```javascript
const multer = require('multer');

const expenseDocsUpload = multer({
  storage: multer.diskStorage({
    destination: (req, file, cb) => cb(null, phase6Dir),
    filename: (req, file, cb) => {
      const ext = path.extname(file.originalname).toLowerCase();
      cb(null, `exp_${Date.now()}_${Math.random().toString(36).slice(2, 10)}${ext}`);
    },
  }),
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 MB
});

// Only run multer for multipart requests
function maybeExpenseDocuments(req, res, next) {
  if ((req.headers['content-type'] || '').includes('multipart/form-data')) {
    return expenseDocsUpload.array('documents', 20)(req, res, next);
  }
  next();
}
```

**Flow:**
1. Flutter sends `multipart/form-data` with files + JSON fields
2. Multer saves files to `uploads/expenses/phase6/`
3. API stores relative path `/uploads/expenses/phase6/filename` in DB
4. `app.use('/uploads', express.static(...))` serves files to client

**On failure:** `unlinkUploadedFiles()` deletes disk files if DB transaction rolls back.

---

### Q22. How does the Flutter app call the Node API?

**Answer:** Centralized `ApiService` with `http` package:

```dart
// Base URL per platform
static const String _webBaseUrl = 'http://localhost:3000/api';
static const String _defaultAndroidBaseUrl = 'http://10.244.33.67:3000/api';

// Every request
headers: {
  'Content-Type': 'application/json',
  'Authorization': 'Bearer $token',
}
```

**Endpoints** defined in `url_api.dart` — mirrors backend routes exactly.

**Multipart upload:** Separate method sends files + form fields for expense receipts.

---

### Q23. How are parallel database queries optimized?

**Answer:** `Promise.all` runs independent queries concurrently:

```javascript
const results = await Promise.all([
  pool.query('SELECT id, name, icon, color FROM expense_categories ORDER BY name'),
  pool.query('SELECT id, rate, label FROM gst_rates WHERE is_active = TRUE ORDER BY rate'),
]);
```

Dashboard stats runs 8 COUNT queries in parallel instead of sequentially — faster response time.

**Caution:** Don't use `Promise.all` for queries that depend on each other's results.

---

### Q24. How is role-based access control enforced in API routes?

**Answer:** JWT payload includes `roleId`. Routes check it before allowing action:

```javascript
const roleId = req.user.roleId;

if (!isManagerOrAdmin(roleId)) {
  return res.status(403).json({ success: false, error: 'Only managers can approve DCRs' });
}

if (!isCaLevel(roleId)) {
  return res.status(403).json({ success: false, error: 'Only Company Admin can do level-2 approval' });
}
```

**Defense in depth:** Flutter hides menu items by role, but API must always enforce — client-side checks can be bypassed.

---

### Q25. How is environment configuration managed?

**Answer:** `dotenv` loads `.env` for secrets and DB config:

```
DB_HOST=localhost
DB_PORT=5432
DB_NAME=plasmagen_2026
DB_USER=postgres
DB_PASSWORD=postgres
JWT_SECRET=your-secret-key
PORT=3000
```

Never commit `.env` to git. Use `process.env.JWT_SECRET` in code.

---

### Q26. How does error handling work in async route handlers?

**Answer:**

```javascript
router.post('/login', async (req, res) => {
  try {
    const result = await pool.query(...);
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('Login error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});
```

**Interview improvement:** Mention unhandled promise rejections crash Node — always wrap async handlers in try/catch or use an express error middleware.

---

### Q27. What is CORS and why is it configured?

**Answer:**

```javascript
app.use(cors({ origin: '*' }));
```

Allows Flutter **web** app (running on `localhost:xxxx`) to call API on `localhost:3000`. Browsers block cross-origin requests without CORS headers.

**Production:** Restrict `origin` to your actual frontend domain instead of `*`.

---

### Q28. How does password hashing work?

**Answer:**

```javascript
const bcrypt = require('bcryptjs');

// Login — compare plain password with stored hash
const valid = await bcrypt.compare(password, user.password_hash);

// Seed data — hash stored in DB
// '$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi' = 'password'
```

**Never store plain passwords.** bcrypt is slow by design (cost factor 10) — resistant to brute force.

---

### Q29. Explain the full API flow for saving a batch expense report.

**Answer:**

```
Flutter (multipart POST /api/expenses/report-batch)
    ↓
Express: authenticate middleware → req.user.userId
    ↓
maybeExpenseDocuments → Multer saves files to disk
    ↓
Validate tourPlanId, expenseDate, each row (category, amount, GST)
    ↓
pool.connect() → BEGIN transaction
    ↓
Loop: INSERT INTO expenses ... RETURNING id
    ↓
Loop: INSERT INTO expense_documents for each file
    ↓
COMMIT → 201 { success: true, data: { ids, count } }
    ↓
On error: ROLLBACK + delete uploaded files from disk
```

---

### Q30. What is the difference between `pool.query()` and `pool.connect()`?

| Method | Use case |
|--------|----------|
| `pool.query(sql, params)` | Single query; connection auto-acquired and released |
| `pool.connect()` | Multiple queries in a transaction; manual `client.release()` required |

**Rule:** Use `connect()` only when you need `BEGIN`/`COMMIT`/`ROLLBACK`.

---

## Part C — Scenario-Based Interview Questions

---

### Scenario 1
*A field agent submits 5 expenses with 3 receipt images. On the 4th INSERT, the database fails. What should happen?*

**Answer:** Transaction rolls back — no partial expenses in DB. Uploaded files should be deleted from disk (`unlinkUploadedFiles`). Client gets `500` with error message. Agent can retry.

---

### Scenario 2
*Manager approves DCR but agent still sees "pending" on their phone. What could be wrong?*

**Answer:** Check if `daily_visit_reports.dcr_status` was synced after `dcr_submissions.status` update. The project explicitly runs a second UPDATE for this. Also check `report_date` vs `submission_date` match in the WHERE clause.

---

### Scenario 3
*Flutter web works on localhost but Android physical device cannot reach API.*

**Answer:** Android cannot use `localhost` (that points to the phone itself). Use LAN IP (`10.244.33.67:3000`) or set `api_base_url_override` in SharedPreferences. Ensure phone and PC are on same Wi-Fi; firewall allows port 3000.

---

### Scenario 4
*How would you add a new "expense category" API endpoint?*

**Answer:**
1. Add route in `backend/src/routes/expenses.js` (or new file)
2. Write SQL: `INSERT INTO expense_categories ... RETURNING *`
3. Mount route in `app.js` if new file
4. Add path constant in `flutter_app/lib/url_api.dart`
5. Call from Flutter via `ApiService.post()`

---

### Scenario 5
*Why use both `receipt_url` on `expenses` and `expense_documents` table?*

**Answer:** `receipt_url` is a quick single-receipt reference (legacy/display). `expense_documents` supports **multiple attachments** per expense (migration 020). Batch report sets `receipt_url` to first document for backward compatibility.

---

## Part D — Quick Revision Cheat Sheet

### PostgreSQL keywords used in project
`SERIAL`, `REFERENCES`, `ON DELETE CASCADE`, `CHECK`, `RETURNING`, `ON CONFLICT DO UPDATE`, `EXCLUDED`, `DATE_TRUNC`, `CURRENT_DATE`, `NOW()`, `JOIN`, `LEFT JOIN`, `COUNT(*)`, `BEGIN`, `COMMIT`, `ROLLBACK`

### Node.js packages used
`express`, `pg`, `jsonwebtoken`, `bcryptjs`, `multer`, `cors`, `dotenv`

### Security checklist
- [x] Parameterized queries (`$1`, `$2`)
- [x] JWT on protected routes
- [x] bcrypt password hashing
- [x] Role checks in API (403)
- [x] File size limits (Multer 5MB)
- [ ] CORS restricted in production (currently `*`)
- [ ] Rate limiting (not implemented yet)

---

*Based on PlasmaGen 2026 codebase — `backend/src/`, `database/migrations/`. June 2026.*
