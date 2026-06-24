const pool = require('./src/config/db');

async function check() {
  try {
    const res = await pool.query(`
      SELECT id, user_id, status, manager_status, ca_status, updated_at 
      FROM tp_expenses 
      WHERE manager_status = 'rejected' OR ca_status = 'rejected' OR status = 'rejected'
      ORDER BY updated_at DESC LIMIT 10
    `);
    console.log(JSON.stringify(res.rows, null, 2));
    process.exit(0);
  } catch (e) {
    console.error(e);
    process.exit(1);
  }
}

check();
