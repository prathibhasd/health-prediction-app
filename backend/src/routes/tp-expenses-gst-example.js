/**
 * Example: Using GST Validation in Express Routes
 * This file demonstrates how to integrate GST validation into your T&E API endpoints
 * 
 * Location: backend/src/routes/tp-expenses-example.js
 * Reference: backend/src/utils/gst_validator.js
 */

const express = require('express');
const router = express.Router();
const db = require('../config/database');
const { validateLodgingExpense, formatGSTNumber, validateLodgingMiddleware } = require('../utils/gst_validator');
const fileUploadMiddleware = require('../middleware/file-upload');

/**
 * Example 1: Create T&E Expense with GST Validation
 * POST /api/tp-expenses
 * 
 * Request body:
 * {
 *   "expense_date": "2026-04-16",
 *   "zone": "Metro",
 *   "food": 500,
 *   "lodging": 2500,
 *   "gst_number": "27AAPPL1234A1Z5",        // Only if lodging > 0
 *   "lodging_attachment_path": "path/to/file.pdf",  // Only if lodging > 0
 *   "bill_available": true
 * }
 */
router.post('/tp-expenses', validateLodgingMiddleware, async (req, res) => {
  try {
    const {
      expense_date,
      zone,
      food,
      convention,
      tel_fax,
      lodging,
      sundry,
      description,
      bill_available,
      gst_number,
      lodging_attachment_path
    } = req.body;

    // Validate all required fields
    if (!expense_date || !zone) {
      return res.status(400).json({
        success: false,
        error: 'Expense date and zone are required'
      });
    }

    // Validate lodging expense with GST and attachment
    // This checks: if lodging > 0, then GST and attachment must be present
    const validation = validateLodgingExpense({
      lodging: lodging || 0,
      gst_number,
      lodging_attachment_path
    });

    if (!validation.isValid) {
      return res.status(400).json({
        success: false,
        error: validation.error
      });
    }

    // Insert expense record
    const query = `
      INSERT INTO tp_expenses 
      (expense_date, zone, food, convention, tel_fax, lodging, sundry, 
       description, bill_available, gst_number, lodging_attachment_path, created_at)
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, NOW())
      RETURNING *;
    `;

    const values = [
      expense_date,
      zone,
      food || 0,
      convention || 0,
      tel_fax || 0,
      lodging || 0,
      sundry || 0,
      description || '',
      bill_available || false,
      gst_number ? formatGSTNumber(gst_number) : null,
      lodging_attachment_path || null
    ];

    const result = await db.query(query, values);

    res.json({
      success: true,
      data: result.rows[0],
      message: 'Expense claim submitted successfully'
    });

  } catch (error) {
    console.error('Error creating expense:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to create expense claim',
      details: error.message
    });
  }
});

/**
 * Example 2: Get Expense with GST Details
 * GET /api/tp-expenses/:id
 */
router.get('/tp-expenses/:id', async (req, res) => {
  try {
    const { id } = req.params;

    const query = `
      SELECT 
        *,
        CASE 
          WHEN gst_number IS NOT NULL THEN 'with_gst'
          ELSE 'without_gst'
        END as gst_status
      FROM tp_expenses
      WHERE id = $1;
    `;

    const result = await db.query(query, [id]);

    if (result.rows.length === 0) {
      return res.status(404).json({
        success: false,
        error: 'Expense not found'
      });
    }

    res.json({
      success: true,
      data: result.rows[0]
    });

  } catch (error) {
    res.status(500).json({
      success: false,
      error: 'Failed to retrieve expense'
    });
  }
});

/**
 * Example 3: Update Expense with GST Re-validation
 * PATCH /api/tp-expenses/:id
 */
router.patch('/tp-expenses/:id', validateLodgingMiddleware, async (req, res) => {
  try {
    const { id } = req.params;
    const { lodging, gst_number, lodging_attachment_path } = req.body;

    // Re-validate lodging expenses
    const validation = validateLodgingExpense({
      lodging: lodging || 0,
      gst_number,
      lodging_attachment_path
    });

    if (!validation.isValid) {
      return res.status(400).json({
        success: false,
        error: validation.error
      });
    }

    // Update query
    const updateFields = [];
    const values = [id];
    let paramIndex = 2;

    if (lodging !== undefined) {
      updateFields.push(`lodging = $${paramIndex++}`);
      values.push(lodging);
    }

    if (gst_number !== undefined) {
      updateFields.push(`gst_number = $${paramIndex++}`);
      values.push(gst_number ? formatGSTNumber(gst_number) : null);
    }

    if (lodging_attachment_path !== undefined) {
      updateFields.push(`lodging_attachment_path = $${paramIndex++}`);
      values.push(lodging_attachment_path);
    }

    if (updateFields.length === 0) {
      return res.status(400).json({
        success: false,
        error: 'No fields to update'
      });
    }

    const query = `
      UPDATE tp_expenses
      SET ${updateFields.join(', ')}, updated_at = NOW()
      WHERE id = $1
      RETURNING *;
    `;

    const result = await db.query(query, values);

    res.json({
      success: true,
      data: result.rows[0],
      message: 'Expense updated successfully'
    });

  } catch (error) {
    console.error('Error updating expense:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to update expense',
      details: error.message
    });
  }
});

/**
 * Example 4: List Expenses with GST Filter
 * GET /api/tp-expenses?has_gst=true
 */
router.get('/tp-expenses', async (req, res) => {
  try {
    const { has_gst, zone, expense_date } = req.query;

    let query = `
      SELECT 
        id, expense_date, zone, lodging, gst_number, 
        lodging_attachment_path, created_at,
        CASE 
          WHEN gst_number IS NOT NULL THEN true
          ELSE false
        END as has_gst
      FROM tp_expenses
      WHERE 1=1
    `;

    const values = [];

    if (has_gst === 'true') {
      query += ` AND gst_number IS NOT NULL`;
    } else if (has_gst === 'false') {
      query += ` AND (gst_number IS NULL OR lodging = 0)`;
    }

    if (zone) {
      query += ` AND zone = $${values.length + 1}`;
      values.push(zone);
    }

    if (expense_date) {
      query += ` AND expense_date = $${values.length + 1}`;
      values.push(expense_date);
    }

    query += ` ORDER BY created_at DESC LIMIT 50;`;

    const result = await db.query(query, values);

    res.json({
      success: true,
      count: result.rows.length,
      data: result.rows
    });

  } catch (error) {
    res.status(500).json({
      success: false,
      error: 'Failed to retrieve expenses'
    });
  }
});

/**
 * Example 5: Export Expenses with GST for Audit
 * GET /api/tp-expenses/export/audit
 */
router.get('/export/audit', async (req, res) => {
  try {
    const { startDate, endDate } = req.query;

    const query = `
      SELECT 
        id,
        user_id,
        expense_date,
        zone,
        food,
        convention,
        tel_fax,
        lodging,
        gst_number,
        lodging_attachment_path,
        (food + convention + tel_fax + lodging) as total_amount,
        bill_available,
        created_at,
        CASE 
          WHEN lodging > 0 AND gst_number IS NULL THEN 'ERROR: Missing GST'
          WHEN lodging > 0 AND gst_number IS NOT NULL THEN 'Valid GST'
          ELSE 'No Lodging'
        END as gst_compliance_status
      FROM tp_expenses
      WHERE expense_date BETWEEN $1 AND $2
      ORDER BY expense_date DESC;
    `;

    const result = await db.query(query, [
      startDate || '2026-01-01',
      endDate || '2026-12-31'
    ]);

    // Generate CSV or JSON export
    res.json({
      success: true,
      records: result.rowCount,
      data: result.rows
    });

  } catch (error) {
    res.status(500).json({
      success: false,
      error: 'Failed to export audit data'
    });
  }
});

module.exports = router;

/**
 * Integration Instructions:
 * 
 * 1. Import the router in your main app.js:
 *    const tpExpensesRouter = require('./routes/tp-expenses-example');
 *    app.use('/api', tpExpensesRouter);
 * 
 * 2. Ensure validator utility is available:
 *    // Already in backend/src/utils/gst_validator.js
 * 
 * 3. Run the migration:
 *    psql -U postgres -d plasmagen_db -f migrations/041_tp_expenses_gst_lodging.sql
 * 
 * 4. Test the endpoints:
 *    POST /api/tp-expenses with GST data
 *    GET /api/tp-expenses?has_gst=true
 *    PATCH /api/tp-expenses/:id to update
 * 
 * 5. Monitor error handling for:
 *    - Missing GST when lodging > 0
 *    - Invalid GST format
 *    - Missing attachment path
 */
