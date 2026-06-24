/// Dummy data for the dashboard analytics sections.
/// Replace with real API data in a future phase.

class DashboardDummyData {
  // Weekly visits chart data (Mon → Sun)
  static const List<double> weeklyVisits = [5, 8, 6, 10, 7, 3, 2];
  static const List<String> weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  // Recent activity
  static const List<ActivityItem> recentActivity = [
    ActivityItem(
      title: 'Visit submitted',
      subtitle: 'Bangalore Blood Bank',
      timeAgo: '2m ago',
      type: ActivityType.visit,
    ),
    ActivityItem(
      title: 'Expense claim uploaded',
      subtitle: '₹3,200 — Travel',
      timeAgo: '1h ago',
      type: ActivityType.expense,
    ),
    ActivityItem(
      title: 'Tour plan approved',
      subtitle: 'May collection plan',
      timeAgo: '3h ago',
      type: ActivityType.approval,
    ),
    ActivityItem(
      title: 'New visit scheduled',
      subtitle: 'Chennai Plasma Center',
      timeAgo: 'Yesterday',
      type: ActivityType.visit,
    ),
    ActivityItem(
      title: 'Check-out recorded',
      subtitle: 'Duration: 6h 42m',
      timeAgo: 'Yesterday',
      type: ActivityType.checkin,
    ),
  ];

  // Expense breakdown
  static const List<ExpenseCategory> expenseCategories = [
    ExpenseCategory(label: 'Travel', amount: 15000, total: 42500),
    ExpenseCategory(label: 'Food', amount: 8500, total: 42500),
    ExpenseCategory(label: 'Accommodation', amount: 12000, total: 42500),
    ExpenseCategory(label: 'Misc', amount: 7000, total: 42500),
  ];

  static const int pendingApprovals = 18;
  static const int tourPlansCount = 32;
  static const int upcomingTourPlans = 5;
  static const String expensesThisMonth = '₹42,500';
}

enum ActivityType { visit, expense, approval, checkin }

class ActivityItem {
  final String title;
  final String subtitle;
  final String timeAgo;
  final ActivityType type;
  const ActivityItem({
    required this.title,
    required this.subtitle,
    required this.timeAgo,
    required this.type,
  });
}

class ExpenseCategory {
  final String label;
  final int amount;
  final int total;
  const ExpenseCategory({
    required this.label,
    required this.amount,
    required this.total,
  });
  double get fraction => total > 0 ? amount / total : 0;
  String get formatted => '₹${_fmt(amount)}';
  static String _fmt(int n) {
    if (n >= 1000) {
      final k = n / 1000;
      return k == k.truncateToDouble() ? '${k.toInt()}k' : '${k.toStringAsFixed(1)}k';
    }
    return n.toString();
  }
}
