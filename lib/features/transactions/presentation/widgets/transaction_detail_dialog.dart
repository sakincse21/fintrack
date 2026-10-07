import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/default_categories.dart';
import '../../../../core/database/database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../quick_add/presentation/quick_add_sheet.dart';
import '../../../settings/providers/settings_provider.dart';

class TransactionDetailDialog extends ConsumerWidget {
  final TransactionWithDetails item;

  const TransactionDetailDialog({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currency = ref.watch(currencyProvider);
    final db = ref.watch(databaseProvider);

    final tx = item.transaction;
    final cat = item.category;
    final acc = item.account;
    final toAcc = item.toAccount;

    final isIncome = tx.type == 'income';
    final isTransfer = tx.type == 'transfer';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final amountColor = AppColors.transactionTypeColor(tx.type);
    final typeTint = AppColors.transactionTypeTint(tx.type, isDark: isDark);

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: typeTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  isTransfer
                      ? Icons.swap_horiz_rounded
                      : IconHelper.getIcon(cat?.icon ?? (isIncome ? 'attach_money' : 'receipt_long')),
                  size: 20,
                  color: amountColor,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                isTransfer ? 'Transfer Details' : (cat?.name ?? 'Transaction'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Big Amount
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  CurrencyFormatter.formatCents(
                    tx.amountCents,
                    symbol: currency.symbol,
                    showSign: isIncome,
                  ),
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: amountColor,
                  ),
                ),
              ),
            ),
            const Divider(),
            const SizedBox(height: 8),

            // Note
            if (tx.note.isNotEmpty) ...[
              _buildDetailRow('Note / Merchant', tx.note, Icons.edit_note_rounded),
              const SizedBox(height: 8),
            ],

            // Type
            _buildDetailRow('Type', tx.type.toUpperCase(), Icons.swap_horiz_rounded, valueColor: amountColor),
            const SizedBox(height: 8),

            // Account
            _buildDetailRow('Account', acc.name, IconHelper.getIcon(acc.icon)),
            const SizedBox(height: 8),

            // Destination Account if transfer
            if (isTransfer && toAcc != null) ...[
              _buildDetailRow('To Account', toAcc.name, IconHelper.getIcon(toAcc.icon)),
              const SizedBox(height: 8),
            ],

            // Transfer Fee & Breakdown if transfer has fee
            if (isTransfer && tx.feeCents > 0) ...[
              _buildDetailRow(
                'Transfer Charge',
                CurrencyFormatter.formatCents(tx.feeCents, symbol: currency.symbol),
                Icons.receipt_long_outlined,
                valueColor: AppColors.expense,
              ),
              const SizedBox(height: 8),
              _buildDetailRow(
                'Total Deducted (${acc.name})',
                CurrencyFormatter.formatCents(tx.amountCents + tx.feeCents, symbol: currency.symbol),
                Icons.account_balance_wallet_outlined,
              ),
              const SizedBox(height: 8),
              if (toAcc != null) ...[
                _buildDetailRow(
                  'Credited (${toAcc.name})',
                  CurrencyFormatter.formatCents(tx.amountCents, symbol: currency.symbol),
                  Icons.savings_outlined,
                  valueColor: AppColors.income,
                ),
                const SizedBox(height: 8),
              ],
            ],

            // Date & Time
            _buildDetailRow(
              'Date & Time',
              '${AppDateUtils.formatFullDate(tx.date)} at ${AppDateUtils.formatTime(tx.date)}',
              Icons.access_time_rounded,
            ),
            const SizedBox(height: 8),

            // Tags
            if (tx.tagIds.isNotEmpty) ...[
              _buildDetailRow('Tags', tx.tagIds, Icons.label_outline_rounded),
              const SizedBox(height: 8),
            ],

            // Recurring indicator
            if (tx.isRecurring) ...[
              _buildDetailRow('Recurring Bill', 'Yes (Auto-generated)', Icons.repeat_rounded),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
      actions: [
        // Delete button
        TextButton.icon(
          onPressed: () async {
            await db.softDeleteTransaction(tx.id);
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Transaction deleted'),
                  action: SnackBarAction(
                    label: 'UNDO',
                    textColor: AppColors.primaryLight,
                    onPressed: () => db.restoreTransaction(tx.id),
                  ),
                ),
              );
            }
          },
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expense, size: 18),
          label: const Text('Delete', style: TextStyle(color: AppColors.expense)),
        ),
        // Edit button
        ElevatedButton.icon(
          onPressed: () {
            Navigator.pop(context);
            QuickAddSheet.show(context, editTransaction: tx);
          },
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Edit'),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon, {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Text('$label:', style: const TextStyle(fontSize: 13, color: Colors.grey)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
