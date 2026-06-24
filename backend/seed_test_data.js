// seed_test_data.js
// Creates two complete test flows for Expenses → DCR Approval testing:
//   1. Kavita Rao (Collecting Agent, id=12) — Collection tour plan at Lilavati Hospital
//   2. Rahul Sharma (Sourcing Agent,   id=2) — Sourcing tour plan at KEM Hospital
//
// Run: node seed_test_data.js

require('dotenv').config();
const { Pool } = require('pg');

const pool = new Pool({
  host:     process.env.DB_HOST     || 'localhost',
  port:     process.env.DB_PORT     || 5432,
  database: process.env.DB_NAME     || 'plasmagen_2026',
  user:     process.env.DB_USER     || 'postgres',
  password: process.env.DB_PASSWORD || 'postgres',
  ssl: false,
});

const TODAY = '2026-03-23';

async function seed() {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // ── 1. Collection Tour Plan — Kavita Rao at Lilavati Hospital ──────────────
    const collTp = await client.query(`
      INSERT INTO tour_plans
        (user_id, blood_bank_id, blood_bank_name, city, plan_date,
         tour_plan_type, status, quantity, created_at, updated_at)
      VALUES ($1, $2, $3, $4, $5, 1, 'accepted', 10, NOW(), NOW())
      RETURNING id
    `, [12, 1, 'Lilavati Hospital Blood Bank', 'Mumbai', TODAY]);
    const collTpId = collTp.rows[0].id;
    console.log(`✅ Collection tour plan created — id=${collTpId} (Kavita Rao)`);

    // ── 2. Sourcing Tour Plan — Rahul Sharma at KEM Hospital ──────────────────
    const srcTp = await client.query(`
      INSERT INTO tour_plans
        (user_id, blood_bank_id, blood_bank_name, city, plan_date,
         tour_plan_type, status, quantity, created_at, updated_at)
      VALUES ($1, $2, $3, $4, $5, 2, 'accepted', 5, NOW(), NOW())
      RETURNING id
    `, [2, 4, 'KEM Hospital Blood Bank', 'Mumbai', TODAY]);
    const srcTpId = srcTp.rows[0].id;
    console.log(`✅ Sourcing tour plan created  — id=${srcTpId} (Rahul Sharma)`);

    // ── 3. Collection Report for Kavita ────────────────────────────────────────
    await client.query(`
      INSERT INTO collection_reports
        (user_id, blood_bank_id, report_date, visit_type, tour_plan_id,
         whole_blood_units, plasma_units, total_units,
         new_donors_registered, repeat_donors,
         status, submitted_at, created_at, updated_at)
      VALUES ($1, $2, $3, 'collection', $4,
              8, 2, 10,
              0, 0,
              'submitted', NOW(), NOW(), NOW())
    `, [12, 1, TODAY, collTpId]);
    console.log(`✅ Collection report created for Kavita (tour_plan_id=${collTpId})`);

    // ── 4. Collection Report for Rahul ─────────────────────────────────────────
    await client.query(`
      INSERT INTO collection_reports
        (user_id, blood_bank_id, report_date, visit_type, tour_plan_id,
         whole_blood_units, plasma_units, total_units,
         new_donors_registered, repeat_donors,
         status, submitted_at, created_at, updated_at)
      VALUES ($1, $2, $3, 'sourcing', $4,
              0, 0, 0,
              12, 8,
              'submitted', NOW(), NOW(), NOW())
    `, [2, 4, TODAY, srcTpId]);
    console.log(`✅ Sourcing report created for Rahul (tour_plan_id=${srcTpId})`);

    // ── 5. DCR Submission for Kavita ───────────────────────────────────────────
    const collDcr = await client.query(`
      INSERT INTO dcr_submissions
        (agent_id, submission_date, visit_date, status,
         total_visits, blood_bank_count, submitted_at,
         manager_status, ca_status, tour_plan_id)
      VALUES ($1, $2, $2, 'pending',
              1, 10, NOW(),
              'pending', 'pending', $3)
      ON CONFLICT ON CONSTRAINT uq_dcr_agent_date DO UPDATE SET
        tour_plan_id     = EXCLUDED.tour_plan_id,
        status           = 'pending',
        manager_status   = 'pending',
        ca_status        = 'pending',
        total_visits     = EXCLUDED.total_visits,
        blood_bank_count = EXCLUDED.blood_bank_count,
        submitted_at     = NOW(),
        updated_at       = NOW()
      RETURNING id
    `, [12, TODAY, collTpId]);
    const collDcrId = collDcr.rows[0].id;
    console.log(`✅ DCR submission created for Kavita — dcr_id=${collDcrId}, tour_plan_id=${collTpId}`);

    // ── 6. DCR Submission for Rahul ────────────────────────────────────────────
    const srcDcr = await client.query(`
      INSERT INTO dcr_submissions
        (agent_id, submission_date, visit_date, status,
         total_visits, blood_bank_count, submitted_at,
         manager_status, ca_status, tour_plan_id)
      VALUES ($1, $2, $2, 'pending',
              1, 0, NOW(),
              'pending', 'pending', $3)
      ON CONFLICT ON CONSTRAINT uq_dcr_agent_date DO UPDATE SET
        tour_plan_id     = EXCLUDED.tour_plan_id,
        status           = 'pending',
        manager_status   = 'pending',
        ca_status        = 'pending',
        total_visits     = EXCLUDED.total_visits,
        blood_bank_count = EXCLUDED.blood_bank_count,
        submitted_at     = NOW(),
        updated_at       = NOW()
      RETURNING id
    `, [2, TODAY, srcTpId]);
    const srcDcrId = srcDcr.rows[0].id;
    console.log(`✅ DCR submission created for Rahul  — dcr_id=${srcDcrId}, tour_plan_id=${srcTpId}`);

    // ── 7. Expenses for Kavita's collection tour plan ──────────────────────────
    await client.query(`
      INSERT INTO expenses
        (tour_plan_id, user_id, category_id, amount, gst_rate,
         expense_date, description, status, created_at, updated_at)
      VALUES
        ($1, $2, 1,  1200.00, 0,  $3, 'Hotel stay - Mumbai',      'pending', NOW(), NOW()),
        ($1, $2, 2,   650.00, 5,  $3, 'Auto + local taxi',        'pending', NOW(), NOW()),
        ($1, $2, 3,   480.00, 5,  $3, 'Meals during field visit', 'pending', NOW(), NOW())
    `, [collTpId, 12, TODAY]);
    console.log(`✅ 3 expenses added for Kavita's collection tour plan`);

    // ── 8. Expenses for Rahul's sourcing tour plan ─────────────────────────────
    await client.query(`
      INSERT INTO expenses
        (tour_plan_id, user_id, category_id, amount, gst_rate,
         expense_date, description, status, created_at, updated_at)
      VALUES
        ($1, $2, 2,   900.00, 5,  $3, 'Bus + auto to KEM',    'pending', NOW(), NOW()),
        ($1, $2, 3,   350.00, 0,  $3, 'Lunch & refreshments', 'pending', NOW(), NOW()),
        ($1, $2, 7,   200.00, 18, $3, 'Mobile data & calls',  'pending', NOW(), NOW())
    `, [srcTpId, 2, TODAY]);
    console.log(`✅ 3 expenses added for Rahul's sourcing tour plan`);

    await client.query('COMMIT');
    console.log('\n🎉 All test data seeded successfully!');
    console.log(`\nTest accounts to use in DCR Approvals:`);
    console.log(`  Collection → Kavita Rao   (kavita.rao)   — DCR id=${collDcrId}, tour_plan_id=${collTpId}`);
    console.log(`  Sourcing   → Rahul Sharma (rahul.sharma) — DCR id=${srcDcrId},  tour_plan_id=${srcTpId}`);
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('❌ Seed error:', err.message);
    process.exit(1);
  } finally {
    client.release();
    await pool.end();
  }
}

seed();
