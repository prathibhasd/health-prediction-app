/// GST (Goods and Services Tax) Validation Utility
/// Provides reusable validation functions for Indian GST numbers

/// Regex pattern for Indian GST number validation
/// Format: 2-digits(state) + 5-letters(PAN prefix) + 4-digits(entity) + 1-letter(check) + 3-alphanumeric
/// Example: 27AAPPL1234A1Z5
const String _gstRegexPattern = r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[A-Z0-9]{3}$';

/// Validates if a GST number matches the Indian GST format
///
/// Parameters:
///   - gstNumber: The GST string to validate
///
/// Returns:
///   - true if GST number is valid
///   - false if empty or doesn't match the regex pattern
///
/// Example:
///   ```dart
///   print(isValidGST('27AAPPL1234A1Z5')); // true
///   print(isValidGST('invalid')); // false
///   ```
bool isValidGST(String gstNumber) {
  if (gstNumber.isEmpty) return false;
  final regex = RegExp(_gstRegexPattern);
  return regex.hasMatch(gstNumber.trim().toUpperCase());
}

/// Validates GST number and returns error message if invalid
///
/// This function is designed to be used with Flutter form validators.
/// Returns null if valid (follows Flutter validator pattern).
///
/// Parameters:
///   - value: The GST number to validate (can be null)
///
/// Returns:
///   - null if GST is valid
///   - Error message string if invalid:
///     - "GST number is required" if empty
///     - "Invalid GST format" if format doesn't match
///
/// Example:
///   ```dart
///   TextFormField(
///     validator: validateGSTNumber,
///   )
///   ```
String? validateGSTNumber(String? value) {
  if (value == null || value.isEmpty) {
    return 'GST number is required';
  }
  if (!isValidGST(value)) {
    return 'Invalid GST format (e.g., 27AAPPL1234A1Z5)';
  }
  return null;
}

/// Formats a GST number to standard uppercase format
///
/// Parameters:
///   - gstNumber: Raw GST string that may contain lowercase or extra spaces
///
/// Returns:
///   - Formatted GST string in uppercase with trimmed whitespace
///
/// Example:
///   ```dart
///   formatGSTNumber('27aappl1234a1z5 '); // Returns '27AAPPL1234A1Z5'
///   ```
String formatGSTNumber(String gstNumber) {
  return gstNumber.trim().toUpperCase();
}

/// Extracts state code from GST number (first 2 digits)
///
/// Parameters:
///   - gstNumber: Valid GST number string
///
/// Returns:
///   - First 2 characters (state code) or null if invalid format
///
/// Example:
///   ```dart
///   getStateCodeFromGST('27AAPPL1234A1Z5'); // Returns '27'
///   ```
String? getStateCodeFromGST(String gstNumber) {
  if (!isValidGST(gstNumber)) return null;
  return gstNumber.substring(0, 2);
}

/// Extracts PAN prefix from GST number (characters 3-7)
///
/// Parameters:
///   - gstNumber: Valid GST number string
///
/// Returns:
///   - 5 characters (PAN prefix) or null if invalid format
///
/// Example:
///   ```dart
///   getPanPrefixFromGST('27AAPPL1234A1Z5'); // Returns 'AAPPL'
///   ```
String? getPanPrefixFromGST(String gstNumber) {
  if (!isValidGST(gstNumber)) return null;
  return gstNumber.substring(2, 7);
}
