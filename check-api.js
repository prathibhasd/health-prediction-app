#!/usr/bin/env node
/**
 * Backend Health Check & API Test
 * 
 * Usage:
 *   node check-api.js [action] [userId] [token]
 * 
 * Actions:
 *   health      - Check if backend is running and DB connected
 *   expenses    - Fetch expenses for a user
 *   create      - Create test expense (requires userId and token)
 *   summary     - Get month summary for current user
 * 
 * Examples:
 *   node check-api.js health
 *   node check-api.js expenses 6
 *   node check-api.js create 6 "Bearer eyJhbGc..."
 */

const http = require('http');
const https = require('https');

const BASE_URL = process.env.API_URL || 'http://localhost:3000';
const action = process.argv[2] || 'health';
const userId = process.argv[3] || '6';
const token = process.argv[4];

console.log(`\n📡 API Health Check\n`);
console.log(`Base URL: ${BASE_URL}`);
console.log(`Action: ${action}`);
console.log(`User ID: ${userId}`);
console.log(`---\n`);

// ─────────────────────────────────────────────────────────────────────────

function request(method, path, body = null, headers = {}) {
  return new Promise((resolve, reject) => {
    const url = new URL(BASE_URL);
    const protocol = url.protocol === 'https:' ? https : http;
    
    const options = {
      hostname: url.hostname,
      port: url.port,
      path,
      method,
      headers: {
        'Content-Type': 'application/json',
        ...headers,
      },
    };

    const req = protocol.request(options, (res) => {
      let data = '';
      res.on('data', (d) => { data += d; });
      res.on('end', () => {
        try {
          resolve({
            status: res.statusCode,
            headers: res.headers,
            body: data ? JSON.parse(data) : null,
            raw: data,
          });
        } catch (e) {
          resolve({
            status: res.statusCode,
            headers: res.headers,
            body: null,
            raw: data,
          });
        }
      });
    });

    req.on('error', reject);
    if (body) req.write(JSON.stringify(body));
    req.end();
  });
}

// ─────────────────────────────────────────────────────────────────────────

async function checkHealth() {
  console.log('✓ Checking if backend is running...\n');
  try {
    const res = await request('GET', '/api/health || /');
    console.log(`Status: ${res.status}`);
    if (res.status === 200 || res.status === 404) {
      console.log('✅ Backend is responding!\n');
    } else {
      console.log('⚠️  Backend returned unexpected status\n');
    }
  } catch (err) {
    console.log(`❌ Cannot connect to backend: ${err.message}`);
    console.log(`   Make sure backend is running with: npm start\n`);
    process.exit(1);
  }
}

async function fetchExpenses() {
  if (!token) {
    console.log('⚠️  No token provided. Using default test token.\n');
    console.log('Usage: node check-api.js expenses [userId] "Bearer YOUR_TOKEN"\n');
  }

  console.log(`Fetching expenses for user ${userId}...\n`);
  const headers = token ? { 'Authorization': token } : {};
  
  try {
    const res = await request('GET', `/api/tp-expenses?userId=${userId}`, null, headers);
    console.log(`Status: ${res.status}`);
    
    if (res.status === 200) {
      const total = res.body?.data?.pagination?.total || 0;
      console.log(`✅ Found ${total} expenses\n`);
      
      if (res.body?.data?.expenses?.length > 0) {
        console.log('Recent expenses:');
        res.body.data.expenses.slice(0, 3).forEach((exp) => {
          console.log(`  • ID ${exp.id}: $${exp.total_price} - Status: ${exp.status} (${exp.created_at})`);
        });
      } else {
        console.log('No expenses found for this user.');
      }
      console.log();
    } else if (res.status === 401) {
      console.log('❌ Unauthorized - invalid or missing token\n');
      console.log('Provide a valid Bearer token:\n  node check-api.js expenses 6 "Bearer YOUR_TOKEN"\n');
    } else {
      console.log(`❌ Error: ${res.status} - ${res.body?.error || 'Unknown'}\n`);
    }
  } catch (err) {
    console.log(`❌ Request failed: ${err.message}\n`);
  }
}

async function createTestExpense() {
  if (!token) {
    console.log('❌ Token required for creating expenses\n');
    console.log('Usage: node check-api.js create [userId] "Bearer YOUR_TOKEN"\n');
    process.exit(1);
  }

  console.log(`Creating test expense for user ${userId}...\n`);
  
  const testExpense = {
    expenseDate: new Date().toISOString().split('T')[0],
    description: 'Test expense from API check script',
    food: 500,
    convention: 200,
    telFax: 100,
    lodging: 1000,
    sundry: 50,
    remarks: 'Automated test',
    billAvailable: true,
  };

  console.log('Payload:');
  console.log(JSON.stringify(testExpense, null, 2));
  console.log();

  try {
    const res = await request(
      'POST',
      '/api/tp-expenses',
      testExpense,
      { 'Authorization': token }
    );

    console.log(`Status: ${res.status}`);
    
    if (res.status === 201) {
      const expense = res.body?.data;
      console.log(`✅ Expense created successfully!\n`);
      console.log(`Expense ID: ${expense?.id}`);
      console.log(`Total: $${expense?.total_price}`);
      console.log(`Status: ${expense?.status}`);
      console.log(`Created: ${expense?.created_at}\n`);
      
      console.log('Next steps:');
      console.log(`  1. Check app: Expense should appear in pending list`);
      console.log(`  2. Query DB:\n     SELECT * FROM tp_expenses WHERE id = ${expense?.id};\n`);
    } else if (res.status === 400) {
      console.log(`❌ Validation error: ${res.body?.error}\n`);
    } else if (res.status === 401) {
      console.log('❌ Unauthorized - invalid token\n');
    } else {
      console.log(`❌ Error: ${res.status} - ${res.body?.error || 'Unknown'}\n`);
      if (res.raw) console.log(`Response: ${res.raw}\n`);
    }
  } catch (err) {
    console.log(`❌ Request failed: ${err.message}\n`);
  }
}

async function fetchMonthlySummary() {
  if (!token) {
    console.log('⚠️  No token provided. Using default test token.\n');
  }

  console.log(`Fetching monthly summary for user ${userId}...\n`);
  const headers = token ? { 'Authorization': token } : {};
  
  try {
    const res = await request('GET', '/api/tp-expenses/month-summary', null, headers);
    console.log(`Status: ${res.status}`);
    
    if (res.status === 200) {
      const data = res.body?.data;
      console.log(`✅ Summary for ${data?.month}:\n`);
      console.log(`Submitted:  ${data?.submitted_count} | $${data?.submitted_amount}`);
      console.log(`Pending:    ${data?.pending_count} | $${data?.pending_amount}`);
      console.log(`Processed:  ${data?.processed_count} | $${data?.processed_amount}`);
      console.log(`Rejected:   ${data?.rejected_count} | $${data?.rejected_amount}\n`);
    } else {
      console.log(`❌ Error: ${res.status} - ${res.body?.error || 'Unknown'}\n`);
    }
  } catch (err) {
    console.log(`❌ Request failed: ${err.message}\n`);
  }
}

// ─────────────────────────────────────────────────────────────────────────

async function main() {
  try {
    switch (action.toLowerCase()) {
      case 'health': return await checkHealth();
      case 'expenses': return await fetchExpenses();
      case 'create': return await createTestExpense();
      case 'summary': return await fetchMonthlySummary();
      default:
        console.log(`Unknown action: ${action}\n`);
        console.log('Available actions:');
        console.log('  health    - Check backend status');
        console.log('  expenses  - List expenses for user');
        console.log('  create    - Create test expense');
        console.log('  summary   - Get monthly summary\n');
    }
  } catch (err) {
    console.error('Fatal error:', err);
    process.exit(1);
  }
}

main();
