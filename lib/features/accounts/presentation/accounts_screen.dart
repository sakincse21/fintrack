import 'package:drift/drift.dart' as drift;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/default_categories.dart';
import '../../../core/database/database.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../settings/providers/settings_provider.dart';
import '../providers/accounts_provider.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  void _showAddEditAccountDialog(BuildContext context, WidgetRef ref, {Account? existing}) {
    final db = ref.read(databaseProvider);
    final currency = ref.read(currencyProvider);

    final nameController = TextEditingController(text: existing?.name ?? '');
    final balanceController = TextEditingController(
      text: existing != null ? (existing.initialBalanceCents / 100.0).toStringAsFixed(2) : '0.00',
    );
    String selectedType = existing?.type ?? 'bank';
    String selectedIcon = existing?.icon ?? 'account_balance';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(existing != null ? 'Edit Account' : 'Add New Account'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Account Name', hintText: 'e.g. Chase Checking, Cash'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(labelText: 'Account Type'),
                    items: const [
                      DropdownMenuItem(value: 'bank', child: Text('Bank Account')),
                      DropdownMenuItem(value: 'cash', child: Text('Cash Wallet')),
                      DropdownMenuItem(value: 'mobile_banking', child: Text('Mobile Wallet / bKash / Venmo')),
                      DropdownMenuItem(value: 'card', child: Text('Credit Card (Liability)')),
                      DropdownMenuItem(value: 'investment', child: Text('Investment')),
                      DropdownMenuItem(value: 'other', child: Text('Other')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          selectedType = val;
                          if (val == 'cash') {
                            selectedIcon = 'payments';
                          } else if (val == 'card') {
                            selectedIcon = 'credit_card';
                          } else if (val == 'mobile_banking') {
                            selectedIcon = 'phone_android';
                          } else {
                            selectedIcon = 'account_balance';
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: balanceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    decoration: InputDecoration(
                      labelText: 'Initial Balance (${currency.symbol})',
                      hintText: 'e.g. 500.00 or -250.00',
                      prefixText: '${currency.symbol} ',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              if (existing != null)
                TextButton(
                  onPressed: () async {
                    // Archive account
                    await (db.update(db.accounts)..where((a) => a.id.equals(existing.id))).write(
                      const AccountsCompanion(isArchived: drift.Value(true)),
                    );
                    if (context.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Archive', style: TextStyle(color: AppColors.expense)),
                ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  final balCents = CurrencyFormatter.parseAmountToCents(
                        balanceController.text,
                        allowNegative: true,
                      ) ??
                      0;

                  if (name.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter an account name')),
                    );
                    return;
                  }

                  if (existing != null) {
                    await (db.update(db.accounts)..where((a) => a.id.equals(existing.id))).write(
                      AccountsCompanion(
                        name: drift.Value(name),
                        type: drift.Value(selectedType),
                        initialBalanceCents: drift.Value(balCents),
                        icon: drift.Value(selectedIcon),
                      ),
                    );
                  } else {
                    await db.into(db.accounts).insert(
                      AccountsCompanion.insert(
                        name: name,
                        type: selectedType,
                        initialBalanceCents: drift.Value(balCents),
                        currency: drift.Value(currency.code),
                        icon: drift.Value(selectedIcon),
                      ),
                    );
                  }
                  if (context.mounted) Navigator.pop(ctx);
                },
                child: Text(existing != null ? 'Save Changes' : 'Create Account'),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() {
      nameController.dispose();
      balanceController.dispose();
    });
  }

  void _showTransferDialog(BuildContext context, WidgetRef ref, List<AccountWithBalance> accounts) {
    final seenIds = <int>{};
    final uniqueAccounts = accounts.where((a) => seenIds.add(a.account.id)).toList();
    if (uniqueAccounts.length < 2) return;

    final db = ref.read(databaseProvider);
    final currency = ref.read(currencyProvider);

    int fromAccountId = uniqueAccounts.first.account.id;
    int toAccountId = uniqueAccounts[1].account.id;
    final amountController = TextEditingController();
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          final toAccounts = uniqueAccounts.where((a) => a.account.id != fromAccountId).toList();
          if (!toAccounts.any((a) => a.account.id == toAccountId)) {
            toAccountId = toAccounts.isNotEmpty ? toAccounts.first.account.id : 0;
          }

          return AlertDialog(
            title: const Text('Account Transfer'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<int>(
                    key: ValueKey('dialog_from_acc_$fromAccountId'),
                    initialValue: fromAccountId,
                    decoration: const InputDecoration(labelText: 'From Account'),
                    items: uniqueAccounts.map((a) => DropdownMenuItem(value: a.account.id, child: Text(a.account.name))).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          fromAccountId = val;
                          final newTo = uniqueAccounts.where((a) => a.account.id != val).toList();
                          if (!newTo.any((a) => a.account.id == toAccountId)) {
                            toAccountId = newTo.isNotEmpty ? newTo.first.account.id : 0;
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  if (toAccounts.isNotEmpty)
                    DropdownButtonFormField<int>(
                      key: ValueKey('dialog_to_acc_${toAccountId}_from_$fromAccountId'),
                      initialValue: toAccountId,
                      decoration: const InputDecoration(labelText: 'To Account'),
                      items: toAccounts
                          .map((a) => DropdownMenuItem(value: a.account.id, child: Text(a.account.name)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => toAccountId = val);
                      },
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Transfer Amount (${currency.symbol})',
                      prefixText: '${currency.symbol} ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    decoration: const InputDecoration(labelText: 'Note (Optional)', hintText: 'e.g. ATM withdrawal'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final cents = CurrencyFormatter.parseAmountToCents(amountController.text);
                  if (cents == null || cents <= 0 || toAccountId == 0 || toAccountId == fromAccountId) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter a valid amount and destination account')),
                    );
                    return;
                  }

                  await db.into(db.transactions).insert(
                    TransactionsCompanion.insert(
                      accountId: fromAccountId,
                      toAccountId: drift.Value(toAccountId),
                      amountCents: cents,
                      type: 'transfer',
                      note: drift.Value(noteController.text.trim()),
                      date: DateTime.now(),
                    ),
                  );
                  if (context.mounted) Navigator.pop(ctx);
                },
                child: const Text('Execute Transfer'),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() {
      amountController.dispose();
      noteController.dispose();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final netWorthAsync = ref.watch(netWorthProvider);
    final currency = ref.watch(currencyProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: const Text('Accounts & Net Worth', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            tooltip: 'Transfer',
            onPressed: () {
              final accounts = netWorthAsync.valueOrNull?.accountsWithBalance ?? [];
              if (accounts.length >= 2) {
                _showTransferDialog(context, ref, accounts);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded, size: 20),
            tooltip: 'Add Account',
            onPressed: () => _showAddEditAccountDialog(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: netWorthAsync.when(
        data: (summary) {
          final assetAccounts = summary.accountsWithBalance.where((a) => !a.isLiability).toList();
          final liabilityAccounts = summary.accountsWithBalance.where((a) => a.isLiability).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Net Worth Gradient Header Card
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF312E81), Color(0xFF4338CA), Color(0xFF6366F1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Net Worth', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
                        Icon(Icons.shield_outlined, color: Colors.white70, size: 18),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      CurrencyFormatter.formatCents(summary.netWorthCents, symbol: currency.symbol),
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Assets', style: TextStyle(color: Colors.white60, fontSize: 11)),
                              Text(
                                CurrencyFormatter.formatCents(summary.totalAssetsCents, symbol: currency.symbol),
                                style: const TextStyle(color: AppColors.primaryLight, fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Liabilities', style: TextStyle(color: Colors.white60, fontSize: 11)),
                              Text(
                                CurrencyFormatter.formatCents(summary.totalLiabilitiesCents, symbol: currency.symbol),
                                style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Asset Allocation Donut Chart (fl_chart)
              _AssetAllocationDonutCard(
                accounts: assetAccounts,
                symbol: currency.symbol,
              ),

              // Transfer Button
              OutlinedButton.icon(
                onPressed: () => _showTransferDialog(context, ref, summary.accountsWithBalance),
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Transfer Between Accounts'),
              ),
              const SizedBox(height: 20),

              // Asset Accounts Section
              const Text('Asset Accounts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              if (assetAccounts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No asset accounts yet', style: TextStyle(color: Colors.grey, fontSize: 13)),
                ),
              ...assetAccounts.map((item) => _buildAccountItemCard(context, ref, item, currency.symbol)),
              const SizedBox(height: 20),

              // Liability Accounts Section
              if (liabilityAccounts.isNotEmpty) ...[
                const Text('Liabilities & Credit Cards', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                ...liabilityAccounts.map((item) => _buildAccountItemCard(context, ref, item, currency.symbol)),
                const SizedBox(height: 20),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading accounts: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditAccountDialog(context, ref),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildAccountItemCard(BuildContext context, WidgetRef ref, AccountWithBalance item, String symbol) {
    final acc = item.account;
    final balCents = item.balanceCents;
    final isNegative = balCents < 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _showAddEditAccountDialog(context, ref, existing: acc),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: Icon(
                    IconHelper.getIcon(acc.icon),
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(acc.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(
                      acc.type.replaceAll('_', ' ').toUpperCase(),
                      style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Text(
                CurrencyFormatter.formatCents(balCents, symbol: symbol),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isNegative ? AppColors.expense : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssetAllocationDonutCard extends StatefulWidget {
  final List<AccountWithBalance> accounts;
  final String symbol;

  const _AssetAllocationDonutCard({
    required this.accounts,
    required this.symbol,
  });

  @override
  State<_AssetAllocationDonutCard> createState() => _AssetAllocationDonutCardState();
}

class _AssetAllocationDonutCardState extends State<_AssetAllocationDonutCard> {
  int _touchedIndex = -1;

  static const List<Color> _palette = [
    AppColors.primary,
    Color(0xFF6366F1), // Indigo
    Color(0xFF0EA5E9), // Sky
    Color(0xFF10B981), // Emerald
    Color(0xFFF59E0B), // Amber
    Color(0xFFEC4899), // Pink
    Color(0xFF8B5CF6), // Purple
    Color(0xFF14B8A6), // Teal
  ];

  @override
  Widget build(BuildContext context) {
    // Filter to only accounts with positive balance
    final positiveAccounts = widget.accounts.where((a) => a.balanceCents > 0).toList();
    if (positiveAccounts.length < 2) return const SizedBox.shrink();

    final totalAssetsCents = positiveAccounts.fold<int>(0, (sum, a) => sum + a.balanceCents);
    if (totalAssetsCents <= 0) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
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
              const Text(
                'Asset Allocation',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${positiveAccounts.length} Accounts',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              SizedBox(
                height: 130,
                width: 130,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    RepaintBoundary(
                      child: PieChart(
                        PieChartData(
                          pieTouchData: PieTouchData(
                            touchCallback: (FlTouchEvent event, pieTouchResponse) {
                              setState(() {
                                if (!event.isInterestedForInteractions ||
                                    pieTouchResponse == null ||
                                    pieTouchResponse.touchedSection == null) {
                                  _touchedIndex = -1;
                                  return;
                                }
                                _touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                              });
                            },
                          ),
                          borderData: FlBorderData(show: false),
                          sectionsSpace: 2.5,
                          centerSpaceRadius: 38,
                          sections: _buildSections(positiveAccounts, totalAssetsCents),
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Assets',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatCompact(totalAssetsCents, symbol: widget.symbol),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: positiveAccounts.take(5).toList().asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    final color = _palette[index % _palette.length];
                    final pct = (item.balanceCents / totalAssetsCents) * 100.0;
                    final isTouched = index == _touchedIndex;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.account.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: isTouched ? FontWeight.w800 : FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${pct.toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<PieChartSectionData> _buildSections(List<AccountWithBalance> accounts, int total) {
    return accounts.asMap().entries.map((entry) {
      final idx = entry.key;
      final acc = entry.value;
      final isTouched = idx == _touchedIndex;
      final radius = isTouched ? 22.0 : 16.0;
      final color = _palette[idx % _palette.length];

      return PieChartSectionData(
        color: color,
        value: acc.balanceCents.toDouble(),
        title: '',
        radius: radius,
      );
    }).toList();
  }
}
