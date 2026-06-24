import 'package:flutter/material.dart';
import '../../../models/visit_model.dart';

/// Apple-style capsule status chip — 10% opacity background, full-opacity text.
class DcrStatusChip extends StatelessWidget {
  final DCRStatus status;
  final bool small;

  const DcrStatusChip({super.key, required this.status, this.small = false});

  @override
  Widget build(BuildContext context) {
    final color = status.color;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 10,
        vertical: small ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: small ? 10 : 11,
          fontWeight: FontWeight.w600,
          color: color,
          letterSpacing: 0.1,
        ),
      ),
    );
  }

  /// Returns the DCRStatus color — useful for calendar dot markers.
  static Color colorFor(DCRStatus s) => s.color;
}
