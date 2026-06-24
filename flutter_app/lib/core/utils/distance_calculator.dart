// lib/core/utils/distance_calculator.dart

/// Distance calculation utilities for travel distance calculations.
class DistanceCalculator {
  // Earth's radius in kilometers
  static const double _earthRadiusKm = 6371;

  /// Calculates the great-circle distance between two points on Earth (Haversine formula)
  ///
  /// Parameters:
  /// - lat1, lon1: First point (e.g., HQ location)
  /// - lat2, lon2: Second point (e.g., blood bank location)
  ///
  /// Returns: Distance in kilometers
  static double calculateDistance({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = (Math.sin(dLat / 2) * Math.sin(dLat / 2)) +
        (Math.cos(_toRadians(lat1)) * Math.cos(_toRadians(lat2)) * Math.sin(dLon / 2) * Math.sin(dLon / 2));

    final c = 2 * Math.asin(Math.sqrt(a));
    final distance = _earthRadiusKm * c;

    return distance.roundToDouble();
  }

  /// Classify travel distance into work location type
  ///
  /// Returns:
  /// - 'hq_allowance' if distance ≤ 50 km
  /// - 'ex_hq_allowance' if distance > 50 and ≤ 150 km
  /// - 'outstation_allowance' if distance > 150 km
  static String classifyDistance(double distanceKm) {
    if (distanceKm <= 50) return 'hq_allowance';
    if (distanceKm <= 150) return 'ex_hq_allowance';
    return 'outstation_allowance';
  }

  /// Convert degrees to radians
  static double _toRadians(double degrees) => degrees * (3.141592653589793 / 180);
}

class Math {
  static double sin(double x) => _sin(x);
  static double cos(double x) => _cos(x);
  static double sqrt(double x) => _sqrt(x);
  static double asin(double x) => _asin(x);

  // Basic trigonometric implementations
  static double _sin(double x) {
    // Normalize x to [-pi, pi]
    const double pi = 3.141592653589793;
    x = x % (2 * pi);
    if (x < 0) x += 2 * pi;
    if (x > pi) x = 2 * pi - x;

    // Taylor series approximation
    double result = x;
    double term = x;
    for (int i = 1; i <= 10; i++) {
      term *= -x * x / ((2 * i) * (2 * i + 1));
      result += term;
    }
    return result;
  }

  static double _cos(double x) {
    // cos(x) = sin(pi/2 - x)
    const double pi = 3.141592653589793;
    return _sin(pi / 2 - x);
  }

  static double _sqrt(double x) {
    if (x < 0) return double.nan;
    if (x == 0) return 0;
    double guess = x;
    double prev = 0;
    while ((guess - prev).abs() > 1e-10) {
      prev = guess;
      guess = (guess + x / guess) / 2;
    }
    return guess;
  }

  static double _asin(double x) {
    if (x < -1 || x > 1) return double.nan;
    // Using Newton's method for asin approximation
    double guess = x;
    for (int i = 0; i < 5; i++) {
      double sinGuess = _sin(guess);
      double cosGuess = _cos(guess);
      guess = guess - (sinGuess - x) / cosGuess;
    }
    return guess;
  }
}
