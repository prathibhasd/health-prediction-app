// ─────────────────────────────────────────────────────────────────────────────
// Dashboard — aggregated statistics for the main dashboard
// Mounted at: /api/dashboard
// ─────────────────────────────────────────────────────────────────────────────
const express = require('express');
const router = express.Router();
const pool = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/dashboard/stats
// Returns aggregated statistics for the dashboard (admin view)
// Includes counts of blood banks, warehouses, agents, visits, collections
// ─────────────────────────────────────────────────────────────────────────────
router.get('/stats', async (req, res) => {
  try {
    const results = await Promise.all([
      // Blood Banks count
      pool.query('SELECT COUNT(*) FROM blood_banks'),
      // Collection Warehouses count (not "warehouses" — that table doesn't exist)
      pool.query(`
        SELECT COUNT(*) FROM collection_warehouses
      `),
      // Plant Warehouses count
      pool.query(`
        SELECT COUNT(*) FROM plant_warehouses
      `),
      // Agents/Users count (excluding admin roles 1, 2)
      pool.query('SELECT COUNT(*) FROM users WHERE role_id NOT IN (1, 2)'),
      // Sourcing Visits (tour_plans)
      pool.query(`
        SELECT COUNT(*) FROM tour_plans 
        WHERE status != 'cancelled'
      `),
      // Collection Visits (dcr_submissions)
      pool.query(`
        SELECT COUNT(*) FROM dcr_submissions 
        WHERE status IN ('submitted', 'approved')
      `),
      // Previous month sourcing visits for trend
      pool.query(`
        SELECT COUNT(*) FROM tour_plans 
        WHERE DATE_TRUNC('month', created_at) = DATE_TRUNC('month', NOW() - INTERVAL '1 month')
        AND status != 'cancelled'
      `),
      // Previous month collection visits for trend
      pool.query(`
        SELECT COUNT(*) FROM dcr_submissions 
        WHERE DATE_TRUNC('month', created_at) = DATE_TRUNC('month', NOW() - INTERVAL '1 month')
        AND status IN ('submitted', 'approved')
      `),
    ]);

    const bloodBanksCount = parseInt(results[0].rows[0].count);
    const collectionWarehousesCount = parseInt(results[1].rows[0].count);
    const plantWarehousesCount = parseInt(results[2].rows[0].count);
    const warehousesCount = collectionWarehousesCount + plantWarehousesCount; // Total warehouses
    const agentsCount = parseInt(results[3].rows[0].count);
    const sourcingVisitsCount = parseInt(results[4].rows[0].count);
    const collectionVisitsCount = parseInt(results[5].rows[0].count);
    const prevSourcingCount = parseInt(results[6].rows[0].count) || 1;
    const prevCollectionCount = parseInt(results[7].rows[0].count) || 1;

    // Calculate trends
    const sourcingTrend = prevSourcingCount > 0
      ? ((sourcingVisitsCount - prevSourcingCount) / prevSourcingCount * 100).toFixed(1)
      : 0;
    const collectionTrend = prevCollectionCount > 0
      ? ((collectionVisitsCount - prevCollectionCount) / prevCollectionCount * 100).toFixed(1)
      : 0;

    res.json({
      success: true,
      data: {
        bloodBanksCount,
        warehousesCount,
        agentsCount,
        sourcingVisitsCount,
        collectionVisitsCount,
        // Trend data (percentages)
        sourcingTrendPercent: parseFloat(sourcingTrend),
        collectionTrendPercent: parseFloat(collectionTrend),
        totalVisitsCount: sourcingVisitsCount + collectionVisitsCount,
        totalVisitsTrendPercent: parseFloat(
          (((sourcingVisitsCount + collectionVisitsCount) - (prevSourcingCount + prevCollectionCount)) 
            / (prevSourcingCount + prevCollectionCount || 1) * 100).toFixed(1)
        ),
      },
    });
  } catch (err) {
    console.error('[Dashboard] GET /stats error:', err);
    res.status(500).json({
      success: false,
      error: 'Failed to fetch dashboard statistics',
    });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/dashboard/weekly-analytics
// Returns weekly visit analytics (sourcing + collection) for the current week
// ─────────────────────────────────────────────────────────────────────────────
router.get('/weekly-analytics', async (req, res) => {
  try {
    // Get current week's start (Sunday) and end (Saturday)
    const today = new Date();
    const startOfWeek = new Date(today);
    startOfWeek.setDate(today.getDate() - today.getDay()); // Sunday
    startOfWeek.setHours(0, 0, 0, 0);

    const endOfWeek = new Date(startOfWeek);
    endOfWeek.setDate(startOfWeek.getDate() + 6); // Saturday
    endOfWeek.setHours(23, 59, 59, 999);

    const startDateStr = startOfWeek.toISOString().split('T')[0];
    const endDateStr = endOfWeek.toISOString().split('T')[0];

    // Query daily sourcing visits (tour_plans) for the week
    const sourcingResult = await pool.query(`
      SELECT 
        DATE(created_at) as visit_date,
        COUNT(*) as count
      FROM tour_plans
      WHERE created_at::date >= $1 AND created_at::date <= $2
        AND status != 'cancelled'
      GROUP BY DATE(created_at)
      ORDER BY visit_date ASC
    `, [startDateStr, endDateStr]);

    // Query daily collection visits (dcr_submissions) for the week
    const collectionResult = await pool.query(`
      SELECT 
        DATE(created_at) as visit_date,
        COUNT(*) as count
      FROM dcr_submissions
      WHERE created_at::date >= $1 AND created_at::date <= $2
        AND status IN ('submitted', 'approved')
      GROUP BY DATE(created_at)
      ORDER BY visit_date ASC
    `, [startDateStr, endDateStr]);

    // Build week array (0-6 for Sun-Sat)
    const weekData = [0, 1, 2, 3, 4, 5, 6].map(dayOffset => {
      const date = new Date(startOfWeek);
      date.setDate(startOfWeek.getDate() + dayOffset);
      const dateStr = date.toISOString().split('T')[0];

      const sourcingCount = sourcingResult.rows.find(r => r.visit_date === dateStr)?.count || 0;
      const collectionCount = collectionResult.rows.find(r => r.visit_date === dateStr)?.count || 0;

      return {
        day: dayOffset,
        date: dateStr,
        sourcing: parseInt(sourcingCount),
        collection: parseInt(collectionCount),
      };
    });

    res.json({
      success: true,
      data: {
        weekStart: startDateStr,
        weekEnd: endDateStr,
        analytics: weekData,
      },
    });
  } catch (err) {
    console.error('[Dashboard] GET /weekly-analytics error:', err);
    res.status(500).json({
      success: false,
      error: 'Failed to fetch weekly analytics',
    });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/dashboard/recent-activity
// Returns recent activities (visits, expenses, approvals) for the activity feed
// ─────────────────────────────────────────────────────────────────────────────
router.get('/recent-activity', async (req, res) => {
  try {
    // Fetch recent visits (tour_plans) with location info
    const visitsResult = await pool.query(`
      SELECT 
        tp.id,
        tp.created_at,
        bb.name as location_name,
        'visit' as activity_type
      FROM tour_plans tp
      LEFT JOIN blood_banks bb ON tp.blood_bank_id = bb.id
      WHERE tp.status != 'cancelled'
      ORDER BY tp.created_at DESC
      LIMIT 1
    `);

    // Fetch recent expenses (tp_expenses) with category info
    const expensesResult = await pool.query(`
      SELECT 
        te.id,
        te.created_at,
        te.total_price,
        te.description,
        'expense' as activity_type
      FROM tp_expenses te
      WHERE te.status = 'approved'
      ORDER BY te.created_at DESC
      LIMIT 1
    `);

    // Fetch recent DCR approvals (dcr_submissions) with approval info
    const approvalsResult = await pool.query(`
      SELECT 
        ds.id,
        ds.created_at,
        ds.manager_status_at,
        'approval' as activity_type
      FROM dcr_submissions ds
      WHERE ds.manager_status = 'approved' AND ds.manager_status_at IS NOT NULL
      ORDER BY ds.manager_status_at DESC
      LIMIT 1
    `);

    // Format activities into activity feed items
    const activities = [];

    if (visitsResult.rows.length > 0) {
      const visit = visitsResult.rows[0];
      activities.push({
        type: 'visit',
        title: 'Visit submitted',
        subtitle: `${visit.location_name || 'Location'} · ${formatTimeAgo(visit.created_at)}`,
        timestamp: new Date(visit.created_at).getTime(),
      });
    }

    if (expensesResult.rows.length > 0) {
      const expense = expensesResult.rows[0];
      activities.push({
        type: 'expense',
        title: 'Expense added',
        subtitle: `₹${parseInt(expense.total_price).toLocaleString('en-IN')} · ${expense.description || 'Travel'}`,
        timestamp: new Date(expense.created_at).getTime(),
      });
    }

    if (approvalsResult.rows.length > 0) {
      const approval = approvalsResult.rows[0];
      activities.push({
        type: 'approval',
        title: 'DCR approved',
        subtitle: `Manager approval · ${formatTimeAgo(approval.manager_status_at)}`,
        timestamp: new Date(approval.manager_status_at).getTime(),
      });
    }

    // Sort by timestamp (most recent first) and limit to 3
    activities.sort((a, b) => b.timestamp - a.timestamp);

    res.json({
      success: true,
      data: {
        activities: activities.slice(0, 3),
      },
    });
  } catch (err) {
    console.error('[Dashboard] GET /recent-activity error:', err);
    res.status(500).json({
      success: false,
      error: 'Failed to fetch recent activities',
    });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// Helper function: format time ago
// ─────────────────────────────────────────────────────────────────────────────
function formatTimeAgo(dateStr) {
  const date = new Date(dateStr);
  const now = new Date();
  const diffMs = now - date;
  const diffMins = Math.floor(diffMs / 60000);
  const diffHours = Math.floor(diffMs / 3600000);
  const diffDays = Math.floor(diffMs / 86400000);

  if (diffMins < 1) return 'just now';
  if (diffMins < 60) return `${diffMins}m ago`;
  if (diffHours < 24) return `${diffHours}h ago`;
  if (diffDays < 7) return `${diffDays}d ago`;

  return date.toLocaleDateString('en-IN');
}

module.exports = router;
