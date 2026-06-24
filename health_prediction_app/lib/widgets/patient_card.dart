// lib/widgets/patient_card.dart - Reusable patient card widget
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/patient_model.dart';

class PatientCard extends StatelessWidget {
  final Patient patient;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const PatientCard({
    Key? key,
    required this.patient,
    required this.onEdit,
    required this.onDelete,
  }) : super(key: key);

  /// Get color based on health prediction remarks
  /// Returns:
  /// - Green: for 'Healthy' remarks
  /// - Red: for remarks containing 'Risk' or 'Low'
  /// - Orange: for remarks containing 'High'
  /// - Blue: for default/unknown remarks
  Color _getRemarkColor() {
    final remark = patient.remarks?.toLowerCase() ?? '';
    
    // Healthy status - green
    if (remark.contains('healthy')) {
      return Colors.green;
    }
    
    // Risk status - red (highest priority for warnings)
    if (remark.contains('risk') || remark.contains('low')) {
      return Colors.red;
    }
    
    // High values warning - orange
    if (remark.contains('high')) {
      return Colors.orange;
    }
    
    // Default color
    return Colors.blue;
  }

  /// Format date to readable format
  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    // Main card container with patient information
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Patient info header: name, email, and ID badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Patient's full name
                      Text(
                        patient.fullName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      // Patient's email address
                      Text(
                        patient.email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Patient ID badge - unique identifier
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Text(
                    '#${patient.id}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Health metrics: Glucose, Haemoglobin, Cholesterol
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _MetricColumn(label: 'Glucose', value: patient.glucose.toStringAsFixed(1)),
                _MetricColumn(label: 'Haemoglobin', value: patient.haemoglobin.toStringAsFixed(1)),
                _MetricColumn(label: 'Cholesterol', value: patient.cholesterol.toStringAsFixed(1)),
              ],
            ),
            const SizedBox(height: 12),

            // Remarks (Health Prediction) - prominent display with bold text
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getRemarkColor().withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: _getRemarkColor().withOpacity(0.4),
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getRemarkIcon(),
                    color: _getRemarkColor(),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      patient.remarks ?? 'No prediction available',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _getRemarkColor(),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Date of birth information
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    'DOB: ${_formatDate(patient.dateOfBirth)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Action buttons: Edit and Delete patient records
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('Edit'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    // Confirm deletion
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Delete Patient?'),
                        content: Text('Are you sure you want to delete ${patient.fullName}?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                              onDelete();
                            },
                            child: const Text('Delete', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.delete, size: 18),
                  label: const Text('Delete'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Get icon based on health prediction remarks
  /// Returns:
  /// - check_circle: for 'Healthy' status (positive indicator)
  /// - warning: for 'Risk' or 'High' values (caution indicator)
  /// - error: for 'Low' values (critical indicator)
  /// - info: for other/unknown remarks
  IconData _getRemarkIcon() {
    final remark = patient.remarks?.toLowerCase() ?? '';
    
    if (remark.contains('healthy')) {
      return Icons.check_circle;
    } else if (remark.contains('risk') || remark.contains('high')) {
      return Icons.warning;
    } else if (remark.contains('low')) {
      return Icons.error;
    }
    return Icons.info;
  }
}

/// Helper widget for displaying a health metric column
/// Shows metric value (bold, blue) and label (grey, small)
/// Used to display Glucose, Haemoglobin, and Cholesterol values in a consistent format
class _MetricColumn extends StatelessWidget {
  final String label;
  final String value;

  const _MetricColumn({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Metric value in bold blue
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 6),
        // Metric label in smaller grey text
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
