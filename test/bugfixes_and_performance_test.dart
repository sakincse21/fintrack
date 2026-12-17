import 'dart:ffi' show DynamicLibrary;
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fintrack/core/database/database.dart';
import 'package:fintrack/core/providers/database_provider.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:fintrack/core/services/recurring_engine_service.dart';
import 'package:fintrack/core/utils/csv_json_export_import.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/features/accounts/providers/accounts_provider.dart';
import 'package:fintrack/features/budgets/providers/budgets_provider.dart';
import 'package:fintrack/features/dashboard/providers/dashboard_provider.dart';
import 'package:fintrack/features/dashboard/providers/safe_to_spend_provider.dart';
import 'package:fintrack/features/loans/providers/loans_provider.dart';
import 'package:fintrack/features/quick_add/presentation/quick_add_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/open.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    open.overrideFor(OperatingSystem.linux, () {
      try {
        return DynamicLibrary.open('libsqlite3.so');
      } catch (_) {
        return DynamicLibrary.open('libsqlite3.so.0');
      }
    });
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AppDatabase createInMemoryDb() {
    return AppDatabase.forTesting(NativeDatabase.memory());
  }

  group('Critical Bugfix Integration Tests', () {
    testWidgets('QuickAddSheet transfer resolves default To Account and guards against double-tap', (tester) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final db = createInMemoryDb();

      try {
        final initialAccounts = await db.getAllAccounts();
        expect(initialAccounts.length, greaterThanOrEqualTo(2));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () => QuickAddSheet.show(context, initialType: 'transfer'),
                    child: const Text('Open Transfer'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Transfer'));
        await tester.pumpAndSettle();

        // Enter $100 using keypad WITHOUT touching the To Account picker
        await tester.tap(find.text('1'));
        await tester.pump();
        await tester.tap(find.text('0'));
        await tester.pump();
        await tester.tap(find.text('0'));
        await tester.pump();

        final saveBtn = find.text('Save Transfer');
        expect(saveBtn, findsOneWidget);

        // Tap Save twice rapidly to verify double-tap guard
        await tester.tap(saveBtn);
        await tester.tap(saveBtn, warnIfMissed: false);
        await tester.pumpAndSettle();

        final txs = await db.select(db.transactions).get();
        expect(txs.length, 1);
        final saved = txs.first;
        expect(saved.type, 'transfer');
        expect(saved.amountCents, 10000);
        expect(saved.toAccountId, isNotNull);
        expect(saved.toAccountId, isNot(equals(saved.accountId)));

        // Verify balances reflect transfer out and transfer in
        final balances = await db.calculateAllAccountBalances();
        final fromAcc = initialAccounts.firstWhere((a) => a.id == saved.accountId);
        final toAcc = initialAccounts.firstWhere((a) => a.id == saved.toAccountId);
        expect(balances[fromAcc.id], fromAcc.initialBalanceCents - 10000);
        expect(balances[toAcc.id], toAcc.initialBalanceCents + 10000);
      } finally {
        // Settle post-save background tasks & drain Drift's 0ms StreamQueryStore close timers inside FakeAsync
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
        await db.close();
        await tester.pump(Duration.zero);
      }
    });

    test('Accounts, Budgets, SafeToSpend, and Dashboard react immediately to new transactions', () async {
      final db = createInMemoryDb();
      addTearDown(() => db.close());

      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      // Keep reactive providers listened
      final accSub = container.listen(accountsWithBalancesProvider, (_, __) {});
      final budgetSub = container.listen(budgetsWithProgressProvider, (_, __) {});
      final dashSub = container.listen(dashboardSummaryProvider, (_, __) {});
      final stsSub = container.listen(safeToSpendProvider, (_, __) {});
      addTearDown(() {
        accSub.close();
        budgetSub.close();
        dashSub.close();
        stsSub.close();
      });

      final accounts = await db.getAllAccounts();
      final categories = await db.getCategories(type: 'expense');
      final acc = accounts.first;
      final cat = categories.first;

      // Wait for initial stream emissions
      await container.read(accountsWithBalancesProvider.future);
      await container.read(budgetsWithProgressProvider.future);
      await container.read(dashboardSummaryProvider.future);

      final now = DateTime.now();
      await db.into(db.budgets).insert(
        BudgetsCompanion.insert(
          categoryId: cat.id,
          amountCents: 10000, // $100
          startDate: DateTime(now.year, now.month, 1),
        ),
      );

      // Insert $25 expense
      await db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          accountId: acc.id,
          categoryId: Value(cat.id),
          amountCents: 2500,
          type: 'expense',
          date: now,
          note: const Value('Lunch'),
        ),
      );

      // Allow asyncMap streams to emit
      await Future.delayed(const Duration(milliseconds: 50));

      final updatedAccs = container.read(accountsWithBalancesProvider).value!;
      final targetAccBal = updatedAccs.firstWhere((a) => a.account.id == acc.id).balanceCents;
      expect(targetAccBal, acc.initialBalanceCents - 2500);

      final updatedBudgets = container.read(budgetsWithProgressProvider).value!;
      expect(updatedBudgets.length, 1);
      expect(updatedBudgets.first.spentCents, 2500);

      final updatedDash = container.read(dashboardSummaryProvider).value!;
      expect(updatedDash.thisMonthExpenseCents, 2500);

      final updatedSts = container.read(safeToSpendProvider).value!;
      expect(updatedSts.hasBudgets, isTrue);
      expect(updatedSts.safeToSpendCents, 7500);
    });

    test('Active Loans and LoanSummary react immediately to partial loan payments', () async {
      final db = createInMemoryDb();
      addTearDown(() => db.close());

      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      final loansSub = container.listen(activeLoansProvider, (_, __) {});
      final summarySub = container.listen(loanSummaryProvider, (_, __) {});
      addTearDown(() {
        loansSub.close();
        summarySub.close();
      });

      final accounts = await db.getAllAccounts();
      final personId = await db.insertPerson(PeopleCompanion.insert(name: 'Alice'));
      final loanId = await db.insertLoan(
        LoansCompanion.insert(
          personId: personId,
          type: 'lent',
          amountCents: 10000,
          accountId: accounts.first.id,
          createdAt: DateTime.now(),
        ),
        createTransaction: false,
      );

      await Future.delayed(const Duration(milliseconds: 40));
      expect(container.read(loanSummaryProvider).value!.totalLentCents, 10000);

      // Record partial $40 payment
      await db.insertLoanPayment(
        LoanPaymentsCompanion.insert(
          loanId: loanId,
          amountCents: 4000,
          accountId: accounts.first.id,
          paidAt: DateTime.now(),
        ),
        createTransaction: false,
      );

      await Future.delayed(const Duration(milliseconds: 40));

      final loans = container.read(activeLoansProvider).value!;
      expect(loans.length, 1);
      expect(loans.first.paidAmountCents, 4000);
      expect(loans.first.remainingCents, 6000);

      final summary = container.read(loanSummaryProvider).value!;
      expect(summary.totalLentCents, 6000);
    });

    test('deleteCategory handles soft-deleted transactions and recurring rules without FK errors', () async {
      final db = createInMemoryDb();
      addTearDown(() => db.close());

      final accounts = await db.getAllAccounts();
      final catId = await db.into(db.categories).insert(
        CategoriesCompanion.insert(name: 'TempCat', type: 'expense'),
      );

      // Soft-deleted transaction referencing TempCat
      final txId = await db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          accountId: accounts.first.id,
          categoryId: Value(catId),
          amountCents: 1200,
          type: 'expense',
          date: DateTime.now(),
        ),
      );
      await db.softDeleteTransaction(txId);

      // Recurring rule referencing TempCat
      final ruleId = await db.into(db.recurringRules).insert(
        RecurringRulesCompanion.insert(
          accountId: accounts.first.id,
          categoryId: Value(catId),
          amountCents: 999,
          type: 'expense',
          frequency: 'monthly',
          nextRunDate: DateTime.now().add(const Duration(days: 10)),
        ),
      );

      // Must succeed with PRAGMA foreign_keys = ON
      await db.deleteCategory(catId);

      final txAfter = await (db.select(db.transactions)..where((t) => t.id.equals(txId))).getSingle();
      final ruleAfter = await (db.select(db.recurringRules)..where((r) => r.id.equals(ruleId))).getSingle();
      expect(txAfter.categoryId, isNull);
      expect(ruleAfter.categoryId, isNull);
    });

    test('Full backup includes archived accounts and restores without FK failures', () async {
      final db1 = createInMemoryDb();
      addTearDown(() => db1.close());

      final archivedAccId = await db1.into(db1.accounts).insert(
        AccountsCompanion.insert(
          name: 'Old Card',
          type: 'card',
          isArchived: const Value(true),
        ),
      );
      await db1.into(db1.transactions).insert(
        TransactionsCompanion.insert(
          accountId: archivedAccId,
          amountCents: 5500,
          type: 'expense',
          date: DateTime(2026, 5, 10),
          note: const Value('Old expense'),
        ),
      );

      final accounts = await db1.getAllAccounts(includeArchived: true);
      final categories = await db1.getCategories();
      final transactions = await db1.select(db1.transactions).get();

      final jsonStr = CsvJsonExporter.exportFullBackupJson(
        accounts: accounts.map((a) => a.toJson()).toList(),
        categories: categories.map((c) => c.toJson()).toList(),
        transactions: transactions.map((t) => t.toJson()).toList(),
        budgets: [],
        goals: [],
        merchantRules: [],
      );
      final parsed = CsvJsonExporter.parseBackupJson(jsonStr)!;

      final db2 = createInMemoryDb();
      addTearDown(() => db2.close());
      await CsvJsonExporter.importBackupData(db: db2, data: parsed);

      final restoredAllAccounts = await db2.getAllAccounts(includeArchived: true);
      final restoredArchived = restoredAllAccounts.where((a) => a.id == archivedAccId).firstOrNull;
      expect(restoredArchived, isNotNull);
      expect(restoredArchived!.isArchived, isTrue);

      final restoredTxs = await db2.select(db2.transactions).get();
      expect(restoredTxs.any((t) => t.accountId == archivedAccId && t.amountCents == 5500), isTrue);
    });

    test('Budgets support rollover carry-over from previous month', () async {
      final db = createInMemoryDb();
      addTearDown(() => db.close());

      final accounts = await db.getAllAccounts();
      final cat = (await db.getCategories(type: 'expense')).first;
      final now = DateTime.now();
      final currentMonthStart = DateTime(now.year, now.month, 1);
      final prevMonthDate = DateTime(now.year, now.month - 1, 15);

      await db.into(db.budgets).insert(
        BudgetsCompanion.insert(
          categoryId: cat.id,
          amountCents: 10000, // $100
          period: const Value('monthly'),
          startDate: currentMonthStart,
          rolloverEnabled: const Value(true),
        ),
      );

      // Previous month spent $60 -> $40 unspent rolls over
      await db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          accountId: accounts.first.id,
          categoryId: Value(cat.id),
          amountCents: 6000,
          type: 'expense',
          date: prevMonthDate,
        ),
      );

      // Current month spent $120 -> with $40 rollover, effective limit is $140, remaining $20
      await db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          accountId: accounts.first.id,
          categoryId: Value(cat.id),
          amountCents: 12000,
          type: 'expense',
          date: DateTime(now.year, now.month, 5),
        ),
      );

      final budgets = await db.watchBudgetsWithProgress(currentMonthStart).first;
      expect(budgets.length, 1);
      final b = budgets.first;
      expect(b.rolloverCents, 4000);
      expect(b.effectiveLimitCents, 14000);
      expect(b.spentCents, 12000);
      expect(b.remainingCents, 2000);
      expect(b.isExceeded, isFalse);
    });

    test('Activity search matches notes, amounts, category names, account names, and recurring filter', () async {
      final db = createInMemoryDb();
      addTearDown(() => db.close());

      final accounts = await db.getAllAccounts();
      final categories = await db.getCategories(type: 'expense');
      final acc = accounts.first;
      final cat = categories.first;

      await db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          accountId: acc.id,
          categoryId: Value(cat.id),
          amountCents: 4550,
          type: 'expense',
          note: const Value('Artisan Espresso'),
          date: DateTime.now(),
          isRecurring: const Value(true),
        ),
      );

      final byAmount = await db.watchTransactionsFiltered(searchQuery: '45.50').first;
      expect(byAmount.length, 1);

      final byCategory = await db.watchTransactionsFiltered(searchQuery: cat.name).first;
      expect(byCategory.length, 1);

      final byAccount = await db.watchTransactionsFiltered(searchQuery: acc.name).first;
      expect(byAccount.length, 1);

      final byRecurring = await db.watchTransactionsFiltered(recurringOnly: true).first;
      expect(byRecurring.length, 1);
    });

    test('CurrencyFormatter.parseAmountToCents supports allowNegative for liability accounts', () {
      expect(CurrencyFormatter.parseAmountToCents('-250.75', allowNegative: true), -25075);
      expect(CurrencyFormatter.parseAmountToCents('-250.75'), 25075);
      expect(CurrencyFormatter.parseAmountToCents('-\$1,200.50', allowNegative: true), -120050);
    });

    test('RecurringEngineService catches up due recurring rules atomically and advances nextRunDate', () async {
      final db = createInMemoryDb();
      addTearDown(() => db.close());

      final accounts = await db.getAllAccounts();
      final cat = (await db.getCategories(type: 'expense')).first;
      final now = DateTime.now();
      final twoMonthsAgo = DateTime(now.year, now.month - 2, now.day > 28 ? 28 : now.day);

      await db.into(db.recurringRules).insert(
        RecurringRulesCompanion.insert(
          accountId: accounts.first.id,
          categoryId: Value(cat.id),
          amountCents: 1500,
          type: 'expense',
          note: const Value('Cloud Backup'),
          frequency: 'monthly',
          nextRunDate: twoMonthsAgo,
        ),
      );

      final engine = RecurringEngineService(db, NotificationService());
      final posted = await engine.processDueRecurringTransactions(currencySymbol: '€');
      expect(posted, greaterThanOrEqualTo(2));

      final txs = await db.select(db.transactions).get();
      expect(txs.where((t) => t.isRecurring && t.note == 'Cloud Backup').length, posted);

      final updatedRule = (await db.select(db.recurringRules).get()).first;
      expect(updatedRule.nextRunDate.isAfter(now), isTrue);
    });
  });
}
