const pool = require('../config/db');
const { getEntitlement } = require('../services/entitlementService');

async function validateExpensePolicy(userId, expenseData) {
  const {
    tourPlanId,
    expenseDate,
    amount, // Total amount proposed
    kmTravelled,
    cityType, // 'Metro' or 'Non-Metro'
    workLocationType,
    fuelClaimEnabled,
    useFlatRate,
    isTeamEngagement,
    odometerStartPhotoUrl,
    odometerEndPhotoUrl,
    travelTicketUrl,
  } = expenseData;

  const errors = [];
  const warnings = [];

  // 0. Fetch User Context (Designation)
  const userRes = await pool.query(
    'SELECT role_name FROM users WHERE id = $1', [userId]
  );
  const designation = userRes.rows[0]?.role_name || 'Executive';

  // 1. Entitlement Limit Checks
  if (amount && workLocationType) {
    const entitlement = getEntitlement({
      designation,
      distance: kmTravelled || 0,
      city_type: cityType || 'Non-Metro',
    });

    // Determine relevant limit based on zone
    let limit = 0;
    if (entitlement.zone === 'HQ' || entitlement.zone === 'EX_HQ') {
      limit = entitlement.daily_allowance || 0;
    } else if (entitlement.zone === 'OUTSTATION') {
      // For outstation, it's more complex (lodging + boarding)
      // If user is using flat rate, check flat rate limit
      if (useFlatRate) {
        limit = entitlement.flat_rate || 0;
      } else {
        limit = (entitlement.lodging_limit || 0) + (entitlement.boarding_limit || 0);
      }
    }

    if (limit > 0 && parseFloat(amount) > limit) {
      warnings.push(`Amount ₹${amount} exceeds the T&E entitlement limit of ₹${limit} for your designation (${designation}).`);
    }
  }

  // 1b. Sunday Travel Check
  if (expenseDate) {
    const day = new Date(expenseDate).getDay();
    if (day === 0) {
      warnings.push('Expense date falls on a Sunday. Sunday travel may require additional justification.');
    }
  }

  // 2. Frequency Rule Checks
  const dateObj = new Date(expenseDate);
  const month = dateObj.getMonth();
  const year = dateObj.getFullYear();
  const quarter = `Q${Math.floor(month / 3) + 1}`;
  const yearQuarter = `${year}-${quarter}`;

  // 2a. Flat Rate once per month
  if (useFlatRate) {
    const flatRes = await pool.query(
      `SELECT id FROM tp_expenses 
       WHERE user_id = $1 
         AND use_flat_rate = TRUE 
         AND date_trunc('month', expense_date) = date_trunc('month', $2::date)
       LIMIT 1`,
      [userId, expenseDate]
    );
    if (flatRes.rows.length > 0) {
      errors.push('Policy Violation: Flat rate allowance can only be claimed once per month.');
    }
  }

  // 2b. Multi-City once per month
  // Note: multi-city is often synonymous with outstation_allowance in this context
  if (workLocationType === 'outstation_allowance') {
    const multiRes = await pool.query(
      `SELECT id FROM tp_expenses 
       WHERE user_id = $1 
         AND work_location_type = 'outstation_allowance'
         AND date_trunc('month', expense_date) = date_trunc('month', $2::date)
       LIMIT 1`,
      [userId, expenseDate]
    );
    // User might be adding another row for the same trip (same tour plan)
    // We should only block if it's a DIFFERENT tour plan
    if (multiRes.rows.length > 0) {
      const existing = multiRes.rows[0];
      // If we are editing or if there's already an outstation claim NOT linked to this tour plan
      // For NEW entries, if ANY outstation claim exists in this month, check if it's the same tour plan
      if (tourPlanId) {
        const samePlanCheck = await pool.query(
          `SELECT id FROM tp_expenses 
           WHERE user_id = $1 
             AND work_location_type = 'outstation_allowance'
             AND tour_plan_id != $2
             AND date_trunc('month', expense_date) = date_trunc('month', $3::date)
           LIMIT 1`,
          [userId, tourPlanId, expenseDate]
        );
        if (samePlanCheck.rows.length > 0) {
          warnings.push('Policy Frequency: Multiple multi-city/outstation claims detected this month.');
        }
      }
    }
  }

  // 2c. Team Engagement once per quarter
  if (isTeamEngagement) {
    const teRes = await pool.query(
      `SELECT id FROM team_engagement_claims 
       WHERE employee_id = $1 
         AND status != 'rejected'
         AND created_at >= date_trunc('quarter', $2::date)
         AND created_at < date_trunc('quarter', $2::date) + interval '3 months'
       LIMIT 1`,
      [userId, expenseDate]
    );
    if (teRes.rows.length > 0) {
      errors.push(`Policy Violation: Team Engagement claims are restricted to once per quarter (${yearQuarter}).`);
    }
  }

  // 3. Document Completeness Check
  if (fuelClaimEnabled && (!odometerStartPhotoUrl || !odometerEndPhotoUrl)) {
    errors.push('Document Incomplete: Odometer start and end photos are mandatory for fuel claims.');
  }

  if ((workLocationType === 'ex_hq_allowance' || workLocationType === 'outstation_allowance') && !travelTicketUrl) {
    errors.push('Document Incomplete: Travel ticket/bus/rail bill is mandatory for Ex HQ or Outstation visits.');
  }

  // 4. Joint Travel Duplicate Check (preventing double fuel claims)
  if (fuelClaimEnabled && odometerStartPhotoUrl) {
    const dupRes = await pool.query(
      `SELECT e.id, u.full_name 
         FROM tp_expenses e
         JOIN users u ON u.id = e.user_id
        WHERE e.odometer_start_photo_url = $1 
          AND e.user_id != $2
          AND e.status != 'rejected'`,
      [odometerStartPhotoUrl, userId]
    );
    if (dupRes.rows.length > 0) {
      errors.push(`Duplicate Claim: This odometer photo has already been used by ${dupRes.rows[0].full_name}.`);
    }
  }

  return {
    isValid: errors.length === 0,
    errors,
    warnings,
  };
}

module.exports = { validateExpensePolicy };
