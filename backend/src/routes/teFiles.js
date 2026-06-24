// teFiles.js — General-purpose file upload for T&E expense attachments.
// POST /api/te/files — accepts a single 'file' field (image or PDF, max 10 MB).
// Returns: { success, url } where url is the static-served path.

const express    = require('express');
const router     = express.Router();
const multer     = require('multer');
const path       = require('path');
const fs         = require('fs');
const authenticate = require('../middleware/auth');

router.use(authenticate);

// ── Storage ───────────────────────────────────────────────────────────────────
const uploadDir = path.join(__dirname, '../../uploads/te');
if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir, { recursive: true });

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, uploadDir),
  filename:    (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase() || '.bin';
    cb(null, `te_${Date.now()}_${Math.random().toString(36).slice(2, 7)}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 10 * 1024 * 1024 }, // 10 MB
  fileFilter: (_req, file, cb) => {
    const allowed = /jpeg|jpg|png|heic|heif|pdf/i;
    if (allowed.test(path.extname(file.originalname))) return cb(null, true);
    cb(new Error('Only images (JPEG/PNG/HEIC) and PDF files are allowed'));
  },
});

// ── POST / ────────────────────────────────────────────────────────────────────
router.post('/', upload.single('file'), (req, res) => {
  if (!req.file) {
    return res.status(400).json({ success: false, error: 'No file provided' });
  }
  // Return a relative URL that is served by the static middleware at /uploads
  const url = `/uploads/te/${req.file.filename}`;
  res.status(201).json({ success: true, url, fileName: req.file.originalname });
});

// Multer error handler
router.use((err, _req, res, _next) => {
  if (err?.code === 'LIMIT_FILE_SIZE') {
    return res.status(413).json({ success: false, error: 'File too large (max 10 MB)' });
  }
  res.status(400).json({ success: false, error: err?.message ?? 'Upload failed' });
});

module.exports = router;
