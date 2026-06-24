const pool = require('./src/config/db');

async function migrate() {
  try {
    console.log('Starting migration for Travel Modes...');

    // 1. Create travel_modes table
    await pool.query(`
      CREATE TABLE IF NOT EXISTS travel_modes (
        id SERIAL PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      );
    `);
    console.log('✅ Table travel_modes created.');

    // 2. Insert initial travel modes
    const modes = ['Personal Vehicle', 'AC Bus', '3-Tier AC Train'];
    for (const mode of modes) {
      await pool.query(`
        INSERT INTO travel_modes (name) 
        VALUES ($1) 
        ON CONFLICT (name) DO NOTHING
      `, [mode]);
    }
    console.log('✅ Travel modes seeded.');

    // 3. Add travel_mode Column to tp_expenses if it doesn't exist
    await pool.query(`
      DO $$
      BEGIN
        IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                       WHERE table_name='tp_expenses' AND column_name='travel_mode') THEN
          ALTER TABLE tp_expenses ADD COLUMN travel_mode TEXT;
        END IF;
      END $$;
    `);
    console.log('✅ travel_mode column added to tp_expenses.');

    console.log('🚀 Migration completed successfully!');
    process.exit(0);
  } catch (err) {
    console.error('❌ Migration failed:', err);
    process.exit(1);
  }
}

migrate();
