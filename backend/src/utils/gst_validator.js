/**
 * GST (Goods and Services Tax) Validation Utility
 * Provides reusable validation functions for Indian GST numbers
 * 
 * Reference: https://www.gst.gov.in/
 * GST Format: 2-digits(state) + 5-letters(PAN) + 4-digits(entity) + 1-letter(check) + 3-alphanumeric
 * Example: 27AAPPL1234A1Z5
 */

// Regex pattern for Indian GST number validation
const GST_REGEX = /^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[A-Z0-9]{3}$/;

/**
 * Validates if a GST number matches the Indian GST format
 * 
 * @param {string} gstNumber - The GST string to validate
 * @returns {boolean} true if valid, false otherwise
 * 
 * @example
 * isValidGST('27AAPPL1234A1Z5'); // true
 * isValidGST('invalid'); // false
 */
function isValidGST(gstNumber) {
  if (!gstNumber || typeof gstNumber !== 'string') return false;
  return GST_REGEX.test(gstNumber.trim().toUpperCase());
}

/**
 * Validates GST number and returns error if invalid
 * Designed for API validation
 * 
 * @param {string} gstNumber - The GST number to validate
 * @returns {object} { isValid: boolean, error: string|null }
 * 
 * @example
 * const result = validateGSTNumber('invalid');
 * if (!result.isValid) {
 *   return res.status(400).json({ error: result.error });
 * }
 */
function validateGSTNumber(gstNumber) {
  if (!gstNumber || gstNumber.trim() === '') {
    return {
      isValid: false,
      error: 'GST number is required'
    };
  }

  if (!isValidGST(gstNumber)) {
    return {
      isValid: false,
      error: 'Invalid GST format. Should be like: 27AAPPL1234A1Z5'
    };
  }

  return {
    isValid: true,
    error: null
  };
}

/**
 * Validates lodging expense with GST and attachment requirements
 * Call this before saving lodging expenses
 * 
 * @param {object} expenseData - { lodging, gst_number, lodging_attachment_path }
 * @returns {object} { isValid: boolean, error: string|null }
 * 
 * @example
 * const result = validateLodgingExpense(req.body);
 * if (!result.isValid) {
 *   return res.status(400).json({ error: result.error });
 * }
 */
function validateLodgingExpense(expenseData) {
  const { lodging, gst_number, lodging_attachment_path } = expenseData;

  // Only validate GST/attachment if lodging amount is present
  if (lodging && lodging > 0) {
    // Check GST is provided
    if (!gst_number || gst_number.trim() === '') {
      return {
        isValid: false,
        error: 'GST number is required for lodging expenses'
      };
    }

    // Validate GST format
    const gstValidation = validateGSTNumber(gst_number);
    if (!gstValidation.isValid) {
      return gstValidation;
    }

    // Check attachment is provided
    if (!lodging_attachment_path || lodging_attachment_path.trim() === '') {
      return {
        isValid: false,
        error: 'Lodging receipt/proof attachment is required'
      };
    }
  }

  return {
    isValid: true,
    error: null
  };
}

/**
 * Formats a GST number to standard uppercase format
 * 
 * @param {string} gstNumber - Raw GST string
 * @returns {string} Uppercase formatted GST
 * 
 * @example
 * formatGSTNumber('27aappl1234a1z5 '); // '27AAPPL1234A1Z5'
 */
function formatGSTNumber(gstNumber) {
  return gstNumber.trim().toUpperCase();
}

/**
 * Extracts state code from GST number (first 2 digits)
 * 
 * @param {string} gstNumber - Valid GST number
 * @returns {string|null} State code or null if invalid
 * 
 * @example
 * getStateCodeFromGST('27AAPPL1234A1Z5'); // '27'
 */
function getStateCodeFromGST(gstNumber) {
  if (!isValidGST(gstNumber)) return null;
  return gstNumber.substring(0, 2);
}

/**
 * Extracts PAN prefix from GST number (characters 3-7)
 * 
 * @param {string} gstNumber - Valid GST number
 * @returns {string|null} PAN prefix or null if invalid
 * 
 * @example
 * getPanPrefixFromGST('27AAPPL1234A1Z5'); // 'AAPPL'
 */
function getPanPrefixFromGST(gstNumber) {
  if (!isValidGST(gstNumber)) return null;
  return gstNumber.substring(2, 7);
}

/**
 * Middleware for validating lodging expenses in Express routes
 * 
 * @example
 * router.post('/expenses', validateLodgingMiddleware, async (req, res) => {
 *   // GST already validated
 * });
 */
function validateLodgingMiddleware(req, res, next) {
  const validation = validateLodgingExpense(req.body);
  
  if (!validation.isValid) {
    return res.status(400).json({
      success: false,
      error: validation.error
    });
  }

  // Format GST if present
  if (req.body.gst_number) {
    req.body.gst_number = formatGSTNumber(req.body.gst_number);
  }

  next();
}

module.exports = {
  GST_REGEX,
  isValidGST,
  validateGSTNumber,
  validateLodgingExpense,
  formatGSTNumber,
  getStateCodeFromGST,
  getPanPrefixFromGST,
  validateLodgingMiddleware
};
