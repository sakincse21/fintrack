import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../settings/providers/settings_provider.dart';

class CashFlowCard extends ConsumerWidget {
  final int incomeCents;
  final int expenseCents;
  final int netCents;

  const CashFlowCard({
    super.key,
    required this.incomeCents,
    required this.expenseCents,
    required this.netCents,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currencyProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isNetPositive = netCents >= 0;

    final savingsRate = incomeCents > 0
        ? ((netCents / incomeCents) * 100.0).clamp(-100.0, 100.0)
        : 0.0;

    return Column(
      children: [
        Row(
          children: [
            // Income Card (↗)
            Expanded(
              child: _buildFlowMetricCard(
                label: 'Income',
                amountCents: incomeCents,
                icon: Icons.arrow_outward_rounded,
                symbol: currency.symbol,
                isDark: isDark,
                accentColor: AppColors.income,
              ),
            ),
            const SizedBox(width: 12),
            // Expense Card (↘)
            Expanded(
              child: _buildFlowMetricCard(
                label: 'Expenses',
                amountCents: expenseCents,
                icon: Icons.arrow_downward_rounded,
                symbol: currency.symbol,
                isDark: isDark,
                accentColor: AppColors.expense,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Net Savings Pill Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isNetPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                    size: 18,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Net Savings',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    CurrencyFormatter.formatCents(
                      netCents,
                      symbol: currency.symbol,
                      showSign: true,
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isNetPositive ? AppColors.income : AppColors.expense,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: (isNetPositive ? AppColors.income : AppColors.expense).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${savingsRate >= 0 ? '+' : ''}${savingsRate.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isNetPositive ? AppColors.income : AppColors.expense,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (incomeCents > 0 || expenseCents > 0) ...[
          const SizedBox(height: 12),
          _buildMiniBarChart(isDark, currency.symbol),
        ],
      ],
    );
  }

  Widget _buildMiniBarChart(bool isDark, String symbol) {
    final maxCents = incomeCents > expenseCents ? incomeCents : expenseCents;
    if (maxCents <= 0) return const SizedBox.shrink();

    final maxY = math.max((maxCents / 100.0) * 1.25, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Flow Comparison',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.income,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'In',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.expense,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Out',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 60,
            child: RepaintBoundary(
              child: ClipRect(
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceEvenly,
                    maxY: maxY,
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => isDark ? AppColors.darkSurfaceElevated : Colors.black87,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final isIncome = group.x == 0;
                          final amt = CurrencyFormatter.formatCents(
                            isIncome ? incomeCents : expenseCents,
                            symbol: symbol,
                          );
                          return BarTooltipItem(
                            '${isIncome ? "Income" : "Expense"}\n$amt',
                            const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                          );
                        },
                      ),
                    ),
                    titlesData: const FlTitlesData(show: false),
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    barGroups: [
                      BarChartGroupData(
                        x: 0,
                        barRods: [
                          BarChartRodData(
                            toY: (incomeCents / 100.0).clamp(0.0, maxY),
                            color: AppColors.income,
                            width: 32,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                          ),
                        ],
                      ),
                      BarChartGroupData(
                        x: 1,
                        barRods: [
                          BarChartRodData(
                            toY: (expenseCents / 100.0).clamp(0.0, maxY),
                            color: AppColors.expense,
                            width: 32,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlowMetricCard({
    required String label,
    required int amountCents,
    required IconData icon,
    required String symbol,
    required bool isDark,
    Color? accentColor,
  }) {
    final activeColor = accentColor ?? (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                ),
              ),
              Icon(
                icon,
                size: 18,
                color: activeColor,
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CurrencyFormatter.formatCents(amountCents, symbol: symbol),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: activeColor,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
