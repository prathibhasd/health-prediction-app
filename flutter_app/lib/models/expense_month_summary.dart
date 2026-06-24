// ExpenseMonthSummary — aggregated dashboard data for a single calendar month.
// Maps to GET /api/tp-expenses/month-summary response.

import 'te_claim_model.dart';

class ExpenseMonthSummary {
  final String month;           // YYYY-MM

  final int    submittedCount;
  final double submittedAmount;

  final int    pendingCount;    // pending + manager-approved (not yet processed)
  final double pendingAmount;

  final int    processedCount;
  final double processedAmount;

  final int    rejectedCount;
  final double rejectedAmount;

  final List<TeClaimModel> recentClaims;

  const ExpenseMonthSummary({
    required this.month,
    required this.submittedCount,
    required this.submittedAmount,
    required this.pendingCount,
    required this.pendingAmount,
    required this.processedCount,
    required this.processedAmount,
    required this.rejectedCount,
    required this.rejectedAmount,
    required this.recentClaims,
  });

  factory ExpenseMonthSummary.fromJson(Map<String, dynamic> j) {
    final rawClaims = (j['recent_claims'] as List<dynamic>?) ?? [];
    return ExpenseMonthSummary(
      month:           j['month']?.toString() ?? '',
      submittedCount:  _i(j['submitted_count']),
      submittedAmount: _d(j['submitted_amount']),
      pendingCount:    _i(j['pending_count']),
      pendingAmount:   _d(j['pending_amount']),
      processedCount:  _i(j['processed_count']),
      processedAmount: _d(j['processed_amount']),
      rejectedCount:   _i(j['rejected_count']),
      rejectedAmount:  _d(j['rejected_amount']),
      recentClaims: rawClaims
          .map((e) => TeClaimModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static int    _i(dynamic v) => (v as num?)?.toInt()    ?? 0;
  static double _d(dynamic v) => (v as num?)?.toDouble() ?? 0;

  bool get isEmpty => submittedCount == 0;
}
