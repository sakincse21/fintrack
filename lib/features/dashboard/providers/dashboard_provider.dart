import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/utils/date_utils.dart';

class DashboardSummary {
  final int totalBalanceCents;
  final int thisMonthIncomeCents;
  final int thisMonthExpenseCents;
  final int thisMonthNetCents;
  final List<CategorySpendSummary> topCategories;

  DashboardSummary({
    required this.totalBalanceCents,
    required this.thisMonthIncomeCents,
    required this.thisMonthExpenseCents,
    required this.thisMonthNetCents,
    required this.topCategories,
  });
}

class CategorySpendSummary {
  final Category category;
  final int amountCents;
  final double percentage;

  CategorySpendSummary({
    required this.category,
    required this.amountCents,
    required this.percentage,
  });
}

final dashboardSummaryProvider = StreamProvider<DashboardSummary>((ref) {
  final db = ref.watch(databaseProvider);

  return db.watchDashboardTrigger().asyncMap((_) async {
    final now = DateTime.now();
    final mStart = AppDateUtils.startOfMonth(now);
    final mEnd = AppDateUtils.endOfMonth(now);

    final results = await Future.wait([
      db.calculateAllAccountBalances(),
      db.select(db.categories).get(),
      db.getMonthlyAggregates(mStart, mEnd),
    ]);

    final balances = results[0] as Map<int, int>;
    final categories = results[1] as List<Category>;
    final monthAgg = results[2] as ({int incomeCents, int expenseCents, Map<int, int> categoryExpenseMap});

    final totalNet = balances.values.fold<int>(0, (sum, b) => sum + b);
    final catMap = {for (var c in categories) c.id: c};

    final inc = monthAgg.incomeCents;
    final exp = monthAgg.expenseCents;
    final net = inc - exp;

    final List<CategorySpendSummary> topCats = [];
    monthAgg.categoryExpenseMap.forEach((cid, amount) {
      final cat = catMap[cid];
      if (cat != null) {
        final pct = exp > 0 ? (amount / exp) : 0.0;
        topCats.add(CategorySpendSummary(category: cat, amountCents: amount, percentage: pct));
      }
    });

    topCats.sort((a, b) => b.amountCents.compareTo(a.amountCents));

    return DashboardSummary(
      totalBalanceCents: totalNet,
      thisMonthIncomeCents: inc,
      thisMonthExpenseCents: exp,
      thisMonthNetCents: net,
      topCategories: topCats,
    );
  });
});

