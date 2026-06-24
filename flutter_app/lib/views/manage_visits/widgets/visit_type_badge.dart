import 'package:flutter/material.dart';
import '../../../models/visit_model.dart';

/// Vertical left-bar badge that indicates the visit type by colour.
/// Mirrors PlanTypeBadge in Tour Planner for visual consistency.
class VisitTypeBadge extends StatelessWidget {
  final VisitType type;

  const VisitTypeBadge({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: type.gradientColors,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          bottomLeft: Radius.circular(12),
        ),
      ),
    );
  }
}

/// Inline pill badge — icon + label. Used in header areas and detail views.
class VisitTypePill extends StatelessWidget {
  final VisitType type;
  final bool small;

  const VisitTypePill({super.key, required this.type, this.small = false});

  @override
  Widget build(BuildContext context) {
    final color = type.color;
    final fs = small ? 10.0 : 11.0;
    final iconSize = small ? 10.0 : 11.0;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: small ? 7 : 9, vertical: small ? 3 : 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(type.icon, size: iconSize, color: color),
          const SizedBox(width: 4),
          Text(
            type.label,
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: fs,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
