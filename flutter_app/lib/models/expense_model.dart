// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Color;
import '../core/theme/app_colors.dart';

// ── Enums ─────────────────────────────────────────────────────────────────────

enum ExpenseStatus {
  pending,
  approved,
  rejected;

  String get label {
    switch (this) {
      case ExpenseStatus.pending:  return 'Pending';
      case ExpenseStatus.approved: return 'Approved';
      case ExpenseStatus.rejected: return 'Rejected';
    }
  }

  Color get color {
    switch (this) {
      case ExpenseStatus.pending:  return AppColors.warning;
      case ExpenseStatus.approved: return AppColors.success;
      case ExpenseStatus.rejected: return AppColors.danger;
    }
  }

  static ExpenseStatus fromString(String? s) {
    switch (s) {
      case 'approved': return ExpenseStatus.approved;
      case 'rejected': return ExpenseStatus.rejected;
      default:         return ExpenseStatus.pending;
    }
  }
}

// ── ExpenseCategoryModel ──────────────────────────────────────────────────────

class ExpenseCategoryModel {
  final int    id;
  final String name;
  final String icon;
  final String colorHex;

  const ExpenseCategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorHex,
  });

  factory ExpenseCategoryModel.fromJson(Map<String, dynamic> j) =>
      ExpenseCategoryModel(
        id:       (j['id'] as num).toInt(),
        name:     j['name']?.toString() ?? '',
        icon:     j['icon']?.toString() ?? 'ellipsis.circle.fill',
        colorHex: j['color']?.toString() ?? '#8E8E93',
      );

  /// Parse the stored hex string (#RRGGBB) to a Flutter Color.
  Color get color {
    final hex = colorHex.replaceAll('#', '');
    if (hex.length != 6) return AppColors.appleGray;
    return Color(int.parse('FF$hex', radix: 16));
  }
}

// ── ExpenseSummary ────────────────────────────────────────────────────────────

class ExpenseSummary {
  final double totalAmount;
  final double totalGst;
  final double grandTotal;
  final int    count;

  const ExpenseSummary({
    required this.totalAmount,
    required this.totalGst,
    required this.grandTotal,
    required this.count,
  });

  static const zero = ExpenseSummary(
    totalAmount: 0, totalGst: 0, grandTotal: 0, count: 0,
  );

  factory ExpenseSummary.fromJson(Map<String, dynamic> j) => ExpenseSummary(
    totalAmount: double.tryParse(j['totalAmount']?.toString() ?? '0') ?? 0,
    totalGst:    double.tryParse(j['totalGst']?.toString()    ?? '0') ?? 0,
    grandTotal:  double.tryParse(j['grandTotal']?.toString()  ?? '0') ?? 0,
    count:       int.tryParse(j['count']?.toString()          ?? '0') ?? 0,
  );
}

// ── ExpenseModel ──────────────────────────────────────────────────────────────

class ExpenseModel {
  final int     id;
  final int     tourPlanId;
  final int     userId;
  final int     categoryId;
  final String  categoryName;
  final String  categoryIcon;
  final String  categoryColorHex;
  final double  amount;
  final double  gstRate;
  final double  gstAmount;
  final double  totalAmount;
  final DateTime expenseDate;
  final String?  description;
  final String?  receiptUrl;
  final ExpenseStatus status;
  final DateTime submittedAt;
  final DateTime createdAt;
  final String?  tourPlanName;

  const ExpenseModel({
    required this.id,
    required this.tourPlanId,
    required this.userId,
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColorHex,
    required this.amount,
    required this.gstRate,
    required this.gstAmount,
    required this.totalAmount,
    required this.expenseDate,
    this.description,
    this.receiptUrl,
    required this.status,
    required this.submittedAt,
    required this.createdAt,
    this.tourPlanName,
  });

  /// Parse the stored hex string to a Flutter Color.
  Color get categoryColor {
    final hex = categoryColorHex.replaceAll('#', '');
    if (hex.length != 6) return AppColors.appleGray;
    return Color(int.parse('FF$hex', radix: 16));
  }

  factory ExpenseModel.fromJson(Map<String, dynamic> j) => ExpenseModel(
    id:              (j['id'] as num).toInt(),
    tourPlanId:      int.tryParse((j['tour_plan_id'] ?? j['tourPlanId'])?.toString() ?? '0') ?? 0,
    userId:          int.tryParse((j['user_id']      ?? j['userId'])?.toString()      ?? '0') ?? 0,
    categoryId:      int.tryParse((j['category_id']  ?? j['categoryId'])?.toString()  ?? '0') ?? 0,
    categoryName:    (j['category_name']  ?? j['categoryName'])?.toString()  ?? '',
    categoryIcon:    (j['category_icon']  ?? j['categoryIcon'])?.toString()  ?? 'ellipsis.circle.fill',
    categoryColorHex:(j['category_color'] ?? j['categoryColor'])?.toString() ?? '#8E8E93',
    amount:          double.tryParse(j['amount']?.toString()                           ?? '0') ?? 0,
    gstRate:         double.tryParse((j['gst_rate']    ?? j['gstRate'])?.toString()    ?? '0') ?? 0,
    gstAmount:       double.tryParse((j['gst_amount']  ?? j['gstAmount'])?.toString()  ?? '0') ?? 0,
    totalAmount:     double.tryParse((j['total_amount']?? j['totalAmount'])?.toString() ?? '0') ?? 0,
    expenseDate:     DateTime.tryParse((j['expense_date'] ?? j['expenseDate'])?.toString() ?? '') ?? DateTime.now(),
    description:     j['description']?.toString(),
    receiptUrl:      (j['receipt_url'] ?? j['receiptUrl'])?.toString(),
    status:          ExpenseStatus.fromString(j['status']?.toString()),
    submittedAt:     DateTime.tryParse((j['submitted_at'] ?? j['submittedAt'])?.toString() ?? '') ?? DateTime.now(),
    createdAt:       DateTime.tryParse((j['created_at']   ?? j['createdAt'])?.toString()   ?? '') ?? DateTime.now(),
    tourPlanName:    (j['tour_plan_name'] ?? j['tourPlanName'])?.toString(),
  );

  ExpenseModel copyWith({
    ExpenseStatus? status,
    int?           categoryId,
    String?        categoryName,
    String?        categoryIcon,
    String?        categoryColorHex,
    double?        amount,
    double?        gstRate,
    double?        gstAmount,
    double?        totalAmount,
    DateTime?      expenseDate,
    String?        description,
    String?        receiptUrl,
  }) =>
      ExpenseModel(
        id:              id,
        tourPlanId:      tourPlanId,
        userId:          userId,
        categoryId:      categoryId      ?? this.categoryId,
        categoryName:    categoryName    ?? this.categoryName,
        categoryIcon:    categoryIcon    ?? this.categoryIcon,
        categoryColorHex:categoryColorHex ?? this.categoryColorHex,
        amount:          amount          ?? this.amount,
        gstRate:         gstRate         ?? this.gstRate,
        gstAmount:       gstAmount       ?? this.gstAmount,
        totalAmount:     totalAmount     ?? this.totalAmount,
        expenseDate:     expenseDate     ?? this.expenseDate,
        description:     description     ?? this.description,
        receiptUrl:      receiptUrl      ?? this.receiptUrl,
        status:          status          ?? this.status,
        submittedAt:     submittedAt,
        createdAt:       createdAt,
        tourPlanName:    tourPlanName,
      );

  // ── Static utilities ────────────────────────────────────────────────────────

  static double computeGst(double amount, double rate) =>
      double.parse((amount * rate / 100).toStringAsFixed(2));

  static double computeTotal(double amount, double rate) =>
      double.parse((amount + amount * rate / 100).toStringAsFixed(2));
}

// ── TourPlanRef ───────────────────────────────────────────────────────────────
// Lightweight reference used in the tour plan card list.

class TourPlanRef {
  final int       id;
  final String    label;
  final DateTime? date;
  final String?   city;
  final String?   status;
  final String?   type;

  const TourPlanRef({
    required this.id,
    required this.label,
    this.date,
    this.city,
    this.status,
    this.type,
  });

  factory TourPlanRef.fromJson(Map<String, dynamic> j) => TourPlanRef(
    id:     (j['id'] as num).toInt(),
    label:  (j['blood_bank_name'] ?? j['bloodBankName'] ?? j['label'] ?? 'Tour Plan ${j['id']}').toString(),
    date:   DateTime.tryParse((j['date'] ?? j['tour_date'] ?? j['tourDate'])?.toString() ?? ''),
    city:   (j['city'])?.toString(),
    status: (j['status'])?.toString(),
    type:   (j['type'] ?? j['plan_type'] ?? j['planType'])?.toString(),
  );

  String get typeLabel {
    switch (type) {
      case 'sourcing': return 'Sourcing';
      case 'both':     return 'Collection + Sourcing';
      default:         return 'Collection';
    }
  }

  Color get statusColor {
    switch (status) {
      case 'accepted':  return const Color(0xFF16A34A);
      case 'rejected':
      case 'cancelled': return const Color(0xFFDC2626);
      case 'pending':   return const Color(0xFFEA580C);
      default:          return const Color(0xFF6B7280);
    }
  }

  String get statusLabel {
    switch (status) {
      case 'accepted':  return 'Accepted';
      case 'rejected':  return 'Rejected';
      case 'cancelled': return 'Cancelled';
      case 'pending':   return 'Pending';
      case 'approved':  return 'Approved';
      default:          return status ?? 'Draft';
    }
  }
}
