const express = require('express');
const cors    = require('cors');
const path    = require('path');
require('dotenv').config();

const app = express();
app.use(cors({ origin: '*' }));
app.use(express.json());

// Serve uploaded logos as static files
app.use('/uploads', express.static(path.join(__dirname, '../uploads')));
app.use(express.urlencoded({ extended: true }));

// Routes
app.use('/api/auth',          require('./routes/auth'));
app.use('/api/report-visits', require('./routes/reportVisits'));
app.use('/api/expenses',      require('./routes/expenses'));
app.use('/api/tour-plans',    require('./routes/tourPlans'));
app.use('/api/blood-banks',   require('./routes/bloodBanks'));
app.use('/api/dcr-approvals', require('./routes/dcrApprovals'));
// Reference / master-data routes (migrations 014-017)
app.use('/api/states',                  require('./routes/states'));
app.use('/api/warehouses',              require('./routes/warehouses'));
app.use('/api/transport-partners',      require('./routes/transportPartners'));
app.use('/api/core-sourcing-blood-banks', require('./routes/coreSourcingBloodBanks'));
app.use('/api/pending-documents',       require('./routes/pendingDocuments'));
app.use('/api/tp-expenses',             require('./routes/tpExpenses'));
app.use('/api/tp-collection-requests', require('./routes/tpCollectionRequests'));
app.use('/api/non-field-work',              require('./routes/nonFieldWork'));
app.use('/api/entity-feature-settings',    require('./routes/entityFeatureSettings'));
app.use('/api/user-report-mappings',       require('./routes/userReportMappings'));
app.use('/api/work-location-mappings',     require('./routes/workLocationMappings'));
app.use('/api/km-mapping',                require('./routes/kmMapping'));
app.use('/api/collection-requests',      require('./routes/collectionRequests'));
app.use('/api/manage-collections',       require('./routes/manageCollections'));
app.use('/api/collection-warehouses',    require('./routes/collectionWarehouses'));
app.use('/api/plant-warehouses',         require('./routes/plantWarehouses'));
const authenticate = require('./middleware/auth');
app.use('/api/profile',     authenticate, require('./routes/profile'));
app.use('/api/dashboard',   authenticate, require('./routes/dashboard'));
app.use('/api/attendance',  authenticate, require('./routes/attendance'));

// Legacy aliases — dashboard calls /api/checkin and /api/checkout directly
const attendanceHandlers = require('./routes/attendance');
app.post('/api/checkin',  authenticate, attendanceHandlers.handleCheckIn);
app.post('/api/checkout', authenticate, attendanceHandlers.handleCheckOut);

// Entity management (Registration module — Super Admin)
app.use('/api/entity-types', require('./routes/entityTypes'));
app.use('/api/entities',     require('./routes/entities'));

// User management
app.use('/api/roles',     require('./routes/roles'));
app.use('/api/countries', require('./routes/countries'));
app.use('/api/users',     require('./routes/users'));

// City Master
app.use('/api/cities',    require('./routes/cities'));

// Warehouse Onboarding
app.use('/api/onboard/warehouses', require('./routes/warehouseOnboarding'));

// Blood Bank Onboarding
app.use('/api/bloodbanks', require('./routes/bloodBankOnboarding'));

// Reports (admin aggregated reports)
app.use('/api/reports', require('./routes/reports'));

// User location tracking (migration 019)
app.use('/api/user-locations', require('./routes/locations'));

// T&E Policy Configuration Engine (Migration 025)
app.use('/api/policy', require('./routes/policy'));
app.use('/api/entitlement',     require('./routes/entitlement'));
app.use('/api/te/files',        require('./routes/teFiles'));
app.use('/api/air-ticket-request',  require('./routes/airTravel'));
app.use('/api/team-engagement',    require('./routes/teamEngagement'));
app.use('/api/expenses/multi-city', require('./routes/multiCityVehicle'));
app.use('/api/approvals',           require('./routes/approvals'));
app.use('/api/approvals',           require('./routes/cooApprovals'));
app.use('/api/notifications',       require('./routes/notifications'));
app.use('/api/lodging-boarding',    require('./routes/lodgingBoarding'));

// Health check
app.get('/api/health', (req, res) => res.json({ status: 'ok', timestamp: new Date() }));

// 404
app.use((req, res) => res.status(404).json({ success: false, error: 'Route not found' }));

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`🚀 PlasmaGen API running on http://localhost:${PORT}`));
