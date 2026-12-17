import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import '../constants/default_categories.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_utils.dart';

part 'database.g.dart';

// --- Tables ---

@DataClassName('Account')
class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get type => text()(); // cash, bank, card, wallet, mobile_banking
  IntColumn get initialBalanceCents => integer().withDefault(const Constant(0))();
  TextColumn get currency => text().withDefault(const Constant('USD'))();
  TextColumn get icon => text().withDefault(const Constant('account_balance'))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
}

@DataClassName('Category')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get type => text()(); // income, expense
  TextColumn get icon => text().withDefault(const Constant('category'))();
  IntColumn get colorValue => integer().withDefault(const Constant(0xFF10B981))();
  IntColumn get parentId => integer().nullable()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
}

@DataClassName('TransactionItem')
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
  IntColumn get amountCents => integer()();
  TextColumn get type => text()(); // income, expense, transfer
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get date => dateTime()();
  TextColumn get tagIds => text().withDefault(const Constant(''))();
  TextColumn get receiptPath => text().nullable()();
  BoolColumn get isRecurring => boolean().withDefault(const Constant(false))();
  IntColumn get recurringId => integer().nullable()();
  IntColumn get toAccountId => integer().nullable().references(Accounts, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  IntColumn get feeCents => integer().withDefault(const Constant(0))();
}

@DataClassName('RecurringRule')
class RecurringRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
  IntColumn get amountCents => integer()();
  TextColumn get type => text()(); // income, expense
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get frequency => text()(); // daily, weekly, monthly, yearly
  IntColumn get interval => integer().withDefault(const Constant(1))();
  DateTimeColumn get nextRunDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get isSubscription => boolean().withDefault(const Constant(false))();
}

@DataClassName('Budget')
class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  IntColumn get amountCents => integer()();
  TextColumn get period => text().withDefault(const Constant('monthly'))(); // weekly, monthly, yearly
  DateTimeColumn get startDate => dateTime()();
  BoolColumn get rolloverEnabled => boolean().withDefault(const Constant(false))();
}

@DataClassName('Goal')
class Goals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  IntColumn get targetAmountCents => integer()();
  IntColumn get currentAmountCents => integer().withDefault(const Constant(0))();
  DateTimeColumn get targetDate => dateTime()();
  IntColumn get linkedAccountId => integer().nullable().references(Accounts, #id)();
}

@DataClassName('Tag')
class Tags extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
}

@DataClassName('MerchantRule')
class MerchantRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get keyword => text().unique()();
  IntColumn get categoryId => integer().references(Categories, #id)();
}

@DataClassName('StreakStateData')
class StreakStates extends Table {
  IntColumn get id => integer().autoIncrement()(); // singleton row id = 1
  IntColumn get currentStreak => integer().withDefault(const Constant(0))();
  IntColumn get longestStreak => integer().withDefault(const Constant(0))();
  TextColumn get lastLoggedDate => text().nullable()(); // 'YYYY-MM-DD'
  IntColumn get graceMissesUsed => integer().withDefault(const Constant(0))();
  TextColumn get graceMissesMonth => text().nullable()(); // 'YYYY-MM'
  IntColumn get freezeAvailable => integer().withDefault(const Constant(2))();
}

@DataClassName('MilestoneAchieved')
class MilestonesAchieved extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get milestoneKey => text().unique()();
  TextColumn get achievedAt => text()(); // ISO timestamp
}

@DataClassName('Person')
class People extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get phone => text().nullable().withLength(max: 20)();
}

@DataClassName('Loan')
class Loans extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get personId => integer().references(People, #id)();
  TextColumn get type => text().withLength(min: 1, max: 20)(); // 'lent' or 'borrowed'
  IntColumn get amountCents => integer()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get reminderOption => text().withDefault(const Constant('none'))(); // none, 1_day, 3_days, 1_week, 2_weeks, 1_month
  TextColumn get note => text().nullable().withLength(max: 500)();
  BoolColumn get isSettled => boolean().withDefault(const Constant(false))();
  DateTimeColumn get settledAt => dateTime().nullable()();
}

@DataClassName('LoanPayment')
class LoanPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get loanId => integer().references(Loans, #id)();
  IntColumn get amountCents => integer()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  DateTimeColumn get paidAt => dateTime()();
  TextColumn get note => text().nullable().withLength(max: 500)();
}

// Joined transaction model for easy UI consumption
class TransactionWithDetails {
  final TransactionItem transaction;
  final Account account;
  final Category? category;
  final Account? toAccount;

  TransactionWithDetails({
    required this.transaction,
    required this.account,
    this.category,
    this.toAccount,
  });
}

// Joined Budget model
class BudgetWithCategory {
  final Budget budget;
  final Category category;
  final int spentCents;
  final int rolloverCents;

  BudgetWithCategory({
    required this.budget,
    required this.category,
    required this.spentCents,
    this.rolloverCents = 0,
  });

  int get effectiveLimitCents => budget.amountCents + rolloverCents;

  double get progress =>
      effectiveLimitCents > 0 ? (spentCents / effectiveLimitCents).clamp(0.0, 2.0) : 0.0;

  int get remainingCents => effectiveLimitCents - spentCents;
  bool get isExceeded => spentCents > effectiveLimitCents;
  bool get isWarning => spentCents >= (effectiveLimitCents * 0.8) && !isExceeded;
}

// Category with pre-aggregated transaction count
class CategoryWithCount {
  final Category category;
  final int transactionCount;

  CategoryWithCount({
    required this.category,
    required this.transactionCount,
  });
}

// Joined Loan model for easy UI consumption
class LoanWithDetails {
  final Loan loan;
  final Person person;
  final Account account;
  final int paidAmountCents;

  LoanWithDetails({
    required this.loan,
    required this.person,
    required this.account,
    required this.paidAmountCents,
  });

  double get progressPercent =>
      loan.amountCents > 0 ? (paidAmountCents / loan.amountCents).clamp(0.0, 1.0) : 0.0;

  int get remainingCents => loan.amountCents - paidAmountCents;

  bool get isOverdue =>
      loan.dueDate != null && DateTime.now().isAfter(loan.dueDate!) && !loan.isSettled;

  String get typeLabel => loan.type == 'lent' ? 'Money Given' : 'Money Received';

  bool get isFullyPaid => paidAmountCents >= loan.amountCents;
}

// Aggregated loan summary for dashboard card
class LoanSummary {
  final int totalLentCents;
  final int totalBorrowedCents;
  final int activeLentCount;
  final int activeBorrowedCount;
  final int overdueCount;

  LoanSummary({
    required this.totalLentCents,
    required this.totalBorrowedCents,
    required this.activeLentCount,
    required this.activeBorrowedCount,
    required this.overdueCount,
  });

  int get netPositionCents => totalLentCents - totalBorrowedCents;
  int get totalActiveCount => activeLentCount + activeBorrowedCount;
  bool get hasActiveLoans => totalActiveCount > 0;
}

@DriftDatabase(tables: [
  Accounts,
  Categories,
  Transactions,
  RecurringRules,
  Budgets,
  Goals,
  Tags,
  MerchantRules,
  StreakStates,
  MilestonesAchieved,
  People,
  Loans,
  LoanPayments,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 5;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'fintrack_db');
  }

  Future<void> _createIndices() async {
    await customStatement('CREATE INDEX IF NOT EXISTS idx_transactions_date ON transactions(date, deleted_at);');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_transactions_account ON transactions(account_id, deleted_at);');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_transactions_to_account ON transactions(to_account_id, deleted_at);');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_transactions_category ON transactions(category_id, deleted_at);');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_transactions_type ON transactions(type, deleted_at);');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_loans_person ON loans(person_id, is_settled);');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_loans_settled ON loans(is_settled);');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_loan_payments_loan ON loan_payments(loan_id);');
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndices();
          await seedDefaultData();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(streakStates);
            await m.createTable(milestonesAchieved);
            await m.addColumn(recurringRules, recurringRules.isSubscription);
          }
          if (from < 3) {
            await m.createTable(people);
            await m.createTable(loans);
            await m.createTable(loanPayments);
          }
          if (from < 4) {
            await m.addColumn(transactions, transactions.feeCents);
          }
          if (from < 5) {
            await _createIndices();
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
          try {
            await customStatement('PRAGMA journal_mode = WAL;');
          } catch (_) {}
          await customStatement('PRAGMA synchronous = NORMAL;');
          await customStatement('PRAGMA temp_store = MEMORY;');
        },
      );

  /// Seeds default accounts, categories, and initial merchant rules
  Future<void> seedDefaultData() async {
    // 1. Seed Accounts
    for (final acc in DefaultCategories.defaultAccounts) {
      await into(accounts).insert(
        AccountsCompanion.insert(
          name: acc['name'] as String,
          type: acc['type'] as String,
          initialBalanceCents: Value(acc['initial_balance_cents'] as int),
          currency: Value(acc['currency'] as String),
          icon: Value(acc['icon'] as String),
        ),
      );
    }

    // 2. Seed Categories & track created IDs
    final categoryIdMap = <String, int>{};

    for (final cat in DefaultCategories.expenseCategories) {
      final id = await into(categories).insert(
        CategoriesCompanion.insert(
          name: cat.name,
          type: cat.type,
          icon: Value(cat.icon),
          colorValue: Value(cat.colorValue),
          isDefault: Value(cat.isDefault),
        ),
      );
      categoryIdMap[cat.name] = id;
    }

    for (final cat in DefaultCategories.incomeCategories) {
      final id = await into(categories).insert(
        CategoriesCompanion.insert(
          name: cat.name,
          type: cat.type,
          icon: Value(cat.icon),
          colorValue: Value(cat.colorValue),
          isDefault: Value(cat.isDefault),
        ),
      );
      categoryIdMap[cat.name] = id;
    }

    // 3. Seed Default Merchant Keyword Rules
    for (final entry in DefaultCategories.defaultMerchantKeywordMapping.entries) {
      final catId = categoryIdMap[entry.value];
      if (catId != null) {
        await into(merchantRules).insert(
          MerchantRulesCompanion.insert(
            keyword: entry.key.toLowerCase(),
            categoryId: catId,
          ),
          mode: InsertMode.insertOrIgnore,
        );
      }
    }
  }

  // --- Transactions Queries & Streams ---

  Stream<List<TransactionWithDetails>> watchRecentTransactions({int limit = 20}) {
    final query = select(transactions).join([
      innerJoin(accounts, accounts.id.equalsExp(transactions.accountId)),
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId)),
      leftOuterJoin(
        alias(accounts, 'to_acc'),
        alias(accounts, 'to_acc').id.equalsExp(transactions.toAccountId),
      ),
    ])
      ..where(transactions.deletedAt.isNull())
      ..orderBy([OrderingTerm.desc(transactions.date), OrderingTerm.desc(transactions.id)])
      ..limit(limit);

    return query.watch().map((rows) {
      return rows.map((row) {
        return TransactionWithDetails(
          transaction: row.readTable(transactions),
          account: row.readTable(accounts),
          category: row.readTableOrNull(categories),
          toAccount: row.readTableOrNull(alias(accounts, 'to_acc')),
        );
      }).toList();
    });
  }

  void _applyTransactionFilters(
    JoinedSelectStatement query, {
    DateTime? startDate,
    DateTime? endDate,
    int? accountId,
    int? categoryId,
    Iterable<int>? categoryIds,
    String? type,
    Iterable<String>? types,
    String? searchQuery,
    String? tag,
    bool recurringOnly = false,
  }) {
    if (startDate != null) {
      query.where(transactions.date.isBiggerOrEqualValue(startDate));
    }
    if (endDate != null) {
      query.where(transactions.date.isSmallerOrEqualValue(endDate));
    }
    if (accountId != null) {
      query.where(transactions.accountId.equals(accountId) | transactions.toAccountId.equals(accountId));
    }
    if (categoryIds != null && categoryIds.isNotEmpty) {
      query.where(transactions.categoryId.isIn(categoryIds));
    } else if (categoryId != null) {
      query.where(transactions.categoryId.equals(categoryId));
    }
    if (types != null && types.isNotEmpty) {
      query.where(transactions.type.isIn(types));
    } else if (type != null && type.isNotEmpty && type != 'all') {
      query.where(transactions.type.equals(type));
    }
    if (recurringOnly) {
      query.where(transactions.isRecurring.equals(true) | transactions.recurringId.isNotNull());
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final clean = searchQuery.trim();
      final term = '%${clean.toLowerCase()}%';
      var searchExpr = transactions.note.lower().like(term) |
          categories.name.lower().like(term) |
          accounts.name.lower().like(term) |
          transactions.tagIds.lower().like(term);

      final parsedCents = CurrencyFormatter.parseAmountToCents(clean);
      if (parsedCents != null && parsedCents > 0) {
        searchExpr = searchExpr | transactions.amountCents.equals(parsedCents);
      }
      query.where(searchExpr);
    }
    if (tag != null && tag.trim().isNotEmpty) {
      query.where(transactions.tagIds.like('%$tag%'));
    }
  }

  Stream<List<TransactionWithDetails>> watchTransactionsFiltered({
    DateTime? startDate,
    DateTime? endDate,
    int? accountId,
    int? categoryId,
    Iterable<int>? categoryIds,
    String? type,
    Iterable<String>? types,
    String? searchQuery,
    String? tag,
    bool recurringOnly = false,
    String sortBy = 'dateDesc',
    int? limit,
  }) {
    final query = select(transactions).join([
      innerJoin(accounts, accounts.id.equalsExp(transactions.accountId)),
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId)),
      leftOuterJoin(
        alias(accounts, 'to_acc'),
        alias(accounts, 'to_acc').id.equalsExp(transactions.toAccountId),
      ),
    ])..where(transactions.deletedAt.isNull());

    _applyTransactionFilters(
      query,
      startDate: startDate,
      endDate: endDate,
      accountId: accountId,
      categoryId: categoryId,
      categoryIds: categoryIds,
      type: type,
      types: types,
      searchQuery: searchQuery,
      tag: tag,
      recurringOnly: recurringOnly,
    );

    switch (sortBy) {
      case 'dateAsc':
        query.orderBy([OrderingTerm.asc(transactions.date), OrderingTerm.asc(transactions.id)]);
        break;
      case 'amountDesc':
        query.orderBy([OrderingTerm.desc(transactions.amountCents), OrderingTerm.desc(transactions.date)]);
        break;
      case 'amountAsc':
        query.orderBy([OrderingTerm.asc(transactions.amountCents), OrderingTerm.desc(transactions.date)]);
        break;
      case 'dateDesc':
      default:
        query.orderBy([OrderingTerm.desc(transactions.date), OrderingTerm.desc(transactions.id)]);
        break;
    }

    if (limit != null) {
      query.limit(limit);
    }

    return query.watch().map((rows) {
      return rows.map((row) {
        return TransactionWithDetails(
          transaction: row.readTable(transactions),
          account: row.readTable(accounts),
          category: row.readTableOrNull(categories),
          toAccount: row.readTableOrNull(alias(accounts, 'to_acc')),
        );
      }).toList();
    });
  }

  Future<List<TransactionWithDetails>> getTransactionsFilteredOnce({
    DateTime? startDate,
    DateTime? endDate,
    int? accountId,
    Iterable<int>? categoryIds,
    Iterable<String>? types,
    String? searchQuery,
    String? tag,
    bool recurringOnly = false,
    String sortBy = 'dateDesc',
  }) {
    final query = select(transactions).join([
      innerJoin(accounts, accounts.id.equalsExp(transactions.accountId)),
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId)),
      leftOuterJoin(
        alias(accounts, 'to_acc'),
        alias(accounts, 'to_acc').id.equalsExp(transactions.toAccountId),
      ),
    ])..where(transactions.deletedAt.isNull());

    _applyTransactionFilters(
      query,
      startDate: startDate,
      endDate: endDate,
      accountId: accountId,
      categoryIds: categoryIds,
      types: types,
      searchQuery: searchQuery,
      tag: tag,
      recurringOnly: recurringOnly,
    );

    switch (sortBy) {
      case 'dateAsc':
        query.orderBy([OrderingTerm.asc(transactions.date), OrderingTerm.asc(transactions.id)]);
        break;
      case 'amountDesc':
        query.orderBy([OrderingTerm.desc(transactions.amountCents), OrderingTerm.desc(transactions.date)]);
        break;
      case 'amountAsc':
        query.orderBy([OrderingTerm.asc(transactions.amountCents), OrderingTerm.desc(transactions.date)]);
        break;
      case 'dateDesc':
      default:
        query.orderBy([OrderingTerm.desc(transactions.date), OrderingTerm.desc(transactions.id)]);
        break;
    }

    return query.get().then((rows) => rows.map((row) {
          return TransactionWithDetails(
            transaction: row.readTable(transactions),
            account: row.readTable(accounts),
            category: row.readTableOrNull(categories),
            toAccount: row.readTableOrNull(alias(accounts, 'to_acc')),
          );
        }).toList());
  }

  Stream<({int count, int incomeCents, int expenseCents})> watchFilteredTransactionTotals({
    DateTime? startDate,
    DateTime? endDate,
    int? accountId,
    Iterable<int>? categoryIds,
    Iterable<String>? types,
    String? searchQuery,
    String? tag,
    bool recurringOnly = false,
  }) {
    final query = select(transactions).join([
      innerJoin(accounts, accounts.id.equalsExp(transactions.accountId), useColumns: false),
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId), useColumns: false),
    ])..where(transactions.deletedAt.isNull());

    _applyTransactionFilters(
      query,
      startDate: startDate,
      endDate: endDate,
      accountId: accountId,
      categoryIds: categoryIds,
      types: types,
      searchQuery: searchQuery,
      tag: tag,
      recurringOnly: recurringOnly,
    );

    return query.watch().map((rows) {
      int inc = 0;
      int exp = 0;
      for (final row in rows) {
        final tx = row.readTable(transactions);
        if (tx.type == 'income') {
          inc += tx.amountCents;
        } else if (tx.type == 'expense') {
          exp += tx.amountCents;
        }
      }
      return (count: rows.length, incomeCents: inc, expenseCents: exp);
    });
  }

  Future<List<({DateTime date, String type, int amountCents})>> getTransactionFlowPointsForDateRange(
    DateTime start,
    DateTime end, {
    Set<int>? accountIds,
    Set<int>? categoryIds,
    String? type,
  }) async {
    final query = selectOnly(transactions)
      ..addColumns([transactions.date, transactions.type, transactions.amountCents])
      ..where(transactions.deletedAt.isNull())
      ..where(transactions.date.isBiggerOrEqualValue(start))
      ..where(transactions.date.isSmallerOrEqualValue(end));

    if (accountIds != null && accountIds.isNotEmpty) {
      query.where(transactions.accountId.isIn(accountIds) | transactions.toAccountId.isIn(accountIds));
    }
    if (categoryIds != null && categoryIds.isNotEmpty) {
      query.where(transactions.categoryId.isIn(categoryIds));
    }
    if (type != null && type != 'all') {
      query.where(transactions.type.equals(type));
    }

    final rows = await query.get();
    return rows.map((r) {
      return (
        date: r.read(transactions.date)!,
        type: r.read(transactions.type)!,
        amountCents: r.read(transactions.amountCents)!,
      );
    }).toList();
  }

  /// Fast SQL-aggregated monthly income, expense, and per-category expense totals for Dashboard
  Future<({int incomeCents, int expenseCents, Map<int, int> categoryExpenseMap})> getMonthlyAggregates(
    DateTime start,
    DateTime end,
  ) async {
    final sumCol = transactions.amountCents.sum();
    final query = selectOnly(transactions)
      ..addColumns([transactions.type, transactions.categoryId, sumCol])
      ..where(
        transactions.deletedAt.isNull() &
            transactions.date.isBiggerOrEqualValue(start) &
            transactions.date.isSmallerOrEqualValue(end),
      )
      ..groupBy([transactions.type, transactions.categoryId]);

    final rows = await query.get();
    int inc = 0;
    int exp = 0;
    final catMap = <int, int>{};

    for (final r in rows) {
      final type = r.read(transactions.type);
      final catId = r.read(transactions.categoryId);
      final total = r.read(sumCol) ?? 0;

      if (type == 'income') {
        inc += total;
      } else if (type == 'expense') {
        exp += total;
        if (catId != null) {
          catMap[catId] = (catMap[catId] ?? 0) + total;
        }
      }
    }

    return (incomeCents: inc, expenseCents: exp, categoryExpenseMap: catMap);
  }

  /// Reactive stream trigger for dashboard / reports watching transaction, account, and category mutations
  Stream<int> watchDashboardTrigger() {
    return customSelect(
      'SELECT 1',
      readsFrom: {transactions, accounts, categories},
    ).watch().map((_) => 1);
  }

  Future<List<TransactionWithDetails>> getTransactionsForDateRange(
    DateTime start,
    DateTime end, {
    Set<int>? accountIds,
    int? accountId,
    Set<int>? categoryIds,
    String? type,
  }) {
    final query = select(transactions).join([
      innerJoin(accounts, accounts.id.equalsExp(transactions.accountId)),
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId)),
      leftOuterJoin(
        alias(accounts, 'to_acc'),
        alias(accounts, 'to_acc').id.equalsExp(transactions.toAccountId),
      ),
    ])
      ..where(transactions.deletedAt.isNull())
      ..where(transactions.date.isBiggerOrEqualValue(start))
      ..where(transactions.date.isSmallerOrEqualValue(end));

    if (accountIds != null && accountIds.isNotEmpty) {
      query.where(transactions.accountId.isIn(accountIds) | transactions.toAccountId.isIn(accountIds));
    } else if (accountId != null) {
      query.where(transactions.accountId.equals(accountId) | transactions.toAccountId.equals(accountId));
    }

    if (categoryIds != null && categoryIds.isNotEmpty) {
      query.where(transactions.categoryId.isIn(categoryIds));
    }

    if (type != null && type != 'all') {
      query.where(transactions.type.equals(type));
    }

    query.orderBy([OrderingTerm.desc(transactions.date)]);

    return query.get().then((rows) => rows.map((row) {
          return TransactionWithDetails(
            transaction: row.readTable(transactions),
            account: row.readTable(accounts),
            category: row.readTableOrNull(categories),
            toAccount: row.readTableOrNull(alias(accounts, 'to_acc')),
          );
        }).toList());
  }

  // Soft delete transaction (for one-tap undo)
  Future<int> softDeleteTransaction(int id) {
    return (update(transactions)..where((t) => t.id.equals(id)))
        .write(TransactionsCompanion(deletedAt: Value(DateTime.now())));
  }

  // Restore soft-deleted transaction
  Future<int> restoreTransaction(int id) {
    return (update(transactions)..where((t) => t.id.equals(id)))
        .write(const TransactionsCompanion(deletedAt: Value(null)));
  }

  // Permanent delete
  Future<int> hardDeleteTransaction(int id) {
    return (delete(transactions)..where((t) => t.id.equals(id))).go();
  }

  // --- Accounts Queries ---

  Stream<List<Account>> watchAllAccounts({bool includeArchived = false}) {
    final query = select(accounts);
    if (!includeArchived) {
      query.where((a) => a.isArchived.equals(false));
    }
    return query.watch();
  }

  Future<List<Account>> getAllAccounts({bool includeArchived = false}) {
    final query = select(accounts);
    if (!includeArchived) {
      query.where((a) => a.isArchived.equals(false));
    }
    return query.get();
  }

  // Fast SQL-aggregated live balance for a single account
  Future<int> calculateAccountBalance(int accountId) async {
    final acc = await (select(accounts)..where((a) => a.id.equals(accountId))).getSingleOrNull();
    if (acc == null) return 0;

    final row = await customSelect(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' AND account_id = :accId THEN amount_cents ELSE 0 END), 0) AS income_tot,
        COALESCE(SUM(CASE WHEN type = 'expense' AND account_id = :accId THEN amount_cents ELSE 0 END), 0) AS expense_tot,
        COALESCE(SUM(CASE WHEN type = 'transfer' AND account_id = :accId THEN (amount_cents + fee_cents) ELSE 0 END), 0) AS transfer_out_tot,
        COALESCE(SUM(CASE WHEN type = 'transfer' AND to_account_id = :accId THEN amount_cents ELSE 0 END), 0) AS transfer_in_tot
      FROM transactions
      WHERE deleted_at IS NULL AND (account_id = :accId OR to_account_id = :accId)
      ''',
      variables: [Variable.withInt(accountId)],
      readsFrom: {transactions},
    ).getSingle();

    final inc = row.read<int>('income_tot');
    final exp = row.read<int>('expense_tot');
    final tfOut = row.read<int>('transfer_out_tot');
    final tfIn = row.read<int>('transfer_in_tot');

    return acc.initialBalanceCents + inc - exp - tfOut + tfIn;
  }

  // Fast single-pass SQL-aggregated live balances for ALL accounts
  Future<Map<int, int>> calculateAllAccountBalances() async {
    final accList = await (select(accounts)..where((a) => a.isArchived.equals(false))).get();
    final balances = <int, int>{for (var a in accList) a.id: a.initialBalanceCents};

    final rows = await customSelect(
      '''
      SELECT
        account_id,
        to_account_id,
        type,
        SUM(amount_cents) AS total_cents,
        SUM(fee_cents) AS total_fee_cents
      FROM transactions
      WHERE deleted_at IS NULL
      GROUP BY account_id, to_account_id, type
      ''',
      readsFrom: {transactions},
    ).get();

    for (final row in rows) {
      final accId = row.read<int>('account_id');
      final toAccId = row.readNullable<int>('to_account_id');
      final type = row.read<String>('type');
      final total = row.read<int>('total_cents');
      final feeTotal = row.readNullable<int>('total_fee_cents') ?? 0;

      if (type == 'income') {
        if (balances.containsKey(accId)) {
          balances[accId] = balances[accId]! + total;
        }
      } else if (type == 'expense') {
        if (balances.containsKey(accId)) {
          balances[accId] = balances[accId]! - total;
        }
      } else if (type == 'transfer') {
        if (balances.containsKey(accId)) {
          balances[accId] = balances[accId]! - (total + feeTotal);
        }
        if (toAccId != null && balances.containsKey(toAccId)) {
          balances[toAccId] = balances[toAccId]! + total;
        }
      }
    }

    return balances;
  }

  /// Reactive stream of all active account balances reacting to both account and transaction mutations
  Stream<Map<int, int>> watchAllAccountBalances() {
    return customSelect(
      'SELECT 1',
      readsFrom: {accounts, transactions},
    ).watch().asyncMap((_) => calculateAllAccountBalances());
  }

  /// Reactive stream of active accounts paired with their SQL-computed balances
  Stream<List<({Account account, int balanceCents})>> watchAccountsWithBalances() {
    return customSelect(
      'SELECT 1',
      readsFrom: {accounts, transactions},
    ).watch().asyncMap((_) async {
      final results = await Future.wait([
        getAllAccounts(),
        calculateAllAccountBalances(),
      ]);
      final accs = results[0] as List<Account>;
      final balances = results[1] as Map<int, int>;
      return accs
          .map((a) => (account: a, balanceCents: balances[a.id] ?? a.initialBalanceCents))
          .toList();
    });
  }

  // --- Categories Queries ---

  Stream<List<CategoryWithCount>> watchCategoriesWithCounts({String? type}) {
    final txCount = transactions.id.count();
    final query = select(categories).join([
      leftOuterJoin(
        transactions,
        transactions.categoryId.equalsExp(categories.id) &
            transactions.deletedAt.isNull(),
        useColumns: false,
      ),
    ]);

    if (type != null && type.isNotEmpty) {
      query.where(categories.type.equals(type));
    }

    query
      ..groupBy([categories.id])
      ..orderBy([
        OrderingTerm.desc(txCount),
        OrderingTerm.asc(categories.name),
      ]);

    return query.watch().map((rows) => rows.map((r) => CategoryWithCount(
          category: r.readTable(categories),
          transactionCount: r.read(txCount) ?? 0,
        )).toList());
  }

  Stream<List<Category>> watchCategories({String? type}) {
    final txCount = transactions.id.count();
    final query = select(categories).join([
      leftOuterJoin(
        transactions,
        transactions.categoryId.equalsExp(categories.id) &
            transactions.deletedAt.isNull(),
        useColumns: false,
      ),
    ]);

    if (type != null && type.isNotEmpty) {
      query.where(categories.type.equals(type));
    }

    query
      ..groupBy([categories.id])
      ..orderBy([
        OrderingTerm.desc(txCount),
        OrderingTerm.asc(categories.name),
      ]);

    return query.watch().map((rows) => rows.map((r) => r.readTable(categories)).toList());
  }

  Future<List<Category>> getCategories({String? type}) {
    final txCount = transactions.id.count();
    final query = select(categories).join([
      leftOuterJoin(
        transactions,
        transactions.categoryId.equalsExp(categories.id) &
            transactions.deletedAt.isNull(),
        useColumns: false,
      ),
    ]);

    if (type != null && type.isNotEmpty) {
      query.where(categories.type.equals(type));
    }

    query
      ..groupBy([categories.id])
      ..orderBy([
        OrderingTerm.desc(txCount),
        OrderingTerm.asc(categories.name),
      ]);

    return query.get().then((rows) => rows.map((r) => r.readTable(categories)).toList());
  }

  Future<int> getCategoryTransactionCount(int categoryId) async {
    final count = transactions.id.count();
    final query = selectOnly(transactions)
      ..addColumns([count])
      ..where(transactions.categoryId.equals(categoryId) & transactions.deletedAt.isNull());
    final result = await query.getSingle();
    return result.read(count) ?? 0;
  }

  Future<int> reassignCategoryTransactions(int oldCategoryId, int newCategoryId) async {
    return transaction(() async {
      await (update(recurringRules)..where((r) => r.categoryId.equals(oldCategoryId)))
          .write(RecurringRulesCompanion(categoryId: Value(newCategoryId)));
      return (update(transactions)..where((t) => t.categoryId.equals(oldCategoryId)))
          .write(TransactionsCompanion(categoryId: Value(newCategoryId)));
    });
  }

  Future<int> deleteCategory(int categoryId) async {
    return transaction(() async {
      // Nullify any lingering FK references (e.g. soft-deleted transactions or recurring rules)
      await (update(transactions)..where((t) => t.categoryId.equals(categoryId)))
          .write(const TransactionsCompanion(categoryId: Value(null)));
      await (update(recurringRules)..where((r) => r.categoryId.equals(categoryId)))
          .write(const RecurringRulesCompanion(categoryId: Value(null)));
      await (delete(budgets)..where((b) => b.categoryId.equals(categoryId))).go();
      await (delete(merchantRules)..where((m) => m.categoryId.equals(categoryId))).go();
      return (delete(categories)..where((c) => c.id.equals(categoryId))).go();
    });
  }

  Future<void> reassignAndDeleteCategory(int oldCategoryId, int newCategoryId) async {
    await transaction(() async {
      await (update(recurringRules)..where((r) => r.categoryId.equals(oldCategoryId)))
          .write(RecurringRulesCompanion(categoryId: Value(newCategoryId)));
      await (update(transactions)..where((t) => t.categoryId.equals(oldCategoryId)))
          .write(TransactionsCompanion(categoryId: Value(newCategoryId)));
      await (delete(budgets)..where((b) => b.categoryId.equals(oldCategoryId))).go();
      await (delete(merchantRules)..where((m) => m.categoryId.equals(oldCategoryId))).go();
      await (delete(categories)..where((c) => c.id.equals(oldCategoryId))).go();
    });
  }

  // --- Merchant Rules & Auto-categorization ---

  Stream<List<MerchantRule>> watchMerchantRules() => select(merchantRules).watch();

  /// Reactive stream of merchant rules joined with category type, pre-sorted longest-keyword-first
  Stream<List<({String keyword, int categoryId, String categoryType})>> watchMerchantRulesWithCategory() {
    final query = select(merchantRules).join([
      innerJoin(categories, categories.id.equalsExp(merchantRules.categoryId)),
    ]);

    return query.watch().map((rows) {
      final list = rows.map((row) {
        final rule = row.readTable(merchantRules);
        final cat = row.readTable(categories);
        return (
          keyword: rule.keyword.toLowerCase(),
          categoryId: rule.categoryId,
          categoryType: cat.type,
        );
      }).toList()
        ..sort((a, b) => b.keyword.length.compareTo(a.keyword.length));
      return list;
    });
  }

  Future<Category?> findCategoryByMerchant(String note, {String? type}) async {
    if (note.trim().isEmpty) return null;
    final lower = note.trim().toLowerCase();

    final query = select(merchantRules).join([
      innerJoin(categories, categories.id.equalsExp(merchantRules.categoryId)),
    ]);
    if (type != null && type.isNotEmpty) {
      query.where(categories.type.equals(type));
    }

    final rows = await query.get();
    final pairs = rows
        .map((r) => (rule: r.readTable(merchantRules), category: r.readTable(categories)))
        .toList()
      ..sort((a, b) => b.rule.keyword.length.compareTo(a.rule.keyword.length));

    for (final p in pairs) {
      if (lower.contains(p.rule.keyword.toLowerCase())) {
        return p.category;
      }
    }
    return null;
  }

  Future<void> saveMerchantRule(String keyword, int categoryId) async {
    final cleanKeyword = keyword.trim().toLowerCase();
    if (cleanKeyword.isEmpty || cleanKeyword.length < 2) return;

    await into(merchantRules).insertOnConflictUpdate(
      MerchantRulesCompanion.insert(
        keyword: cleanKeyword,
        categoryId: categoryId,
      ),
    );
  }

  // --- Budgets ---

  ({DateTime start, DateTime end, DateTime prevStart, DateTime prevEnd}) _resolveBudgetWindow(
    String period,
    DateTime monthDate,
  ) {
    switch (period.toLowerCase()) {
      case 'weekly':
        final now = DateTime.now();
        final anchor = (monthDate.year == now.year && monthDate.month == now.month)
            ? now
            : DateTime(monthDate.year, monthDate.month, 1);
        final weekStart = AppDateUtils.startOfDay(anchor.subtract(Duration(days: anchor.weekday - 1)));
        final weekEnd = AppDateUtils.endOfDay(weekStart.add(const Duration(days: 6)));
        return (
          start: weekStart,
          end: weekEnd,
          prevStart: weekStart.subtract(const Duration(days: 7)),
          prevEnd: weekEnd.subtract(const Duration(days: 7)),
        );
      case 'yearly':
        return (
          start: AppDateUtils.startOfYear(monthDate),
          end: AppDateUtils.endOfYear(monthDate),
          prevStart: AppDateUtils.startOfYear(DateTime(monthDate.year - 1, 1, 1)),
          prevEnd: AppDateUtils.endOfYear(DateTime(monthDate.year - 1, 1, 1)),
        );
      case 'monthly':
      default:
        final prevMonth = DateTime(monthDate.year, monthDate.month - 1, 1);
        return (
          start: AppDateUtils.startOfMonth(monthDate),
          end: AppDateUtils.endOfMonth(monthDate),
          prevStart: AppDateUtils.startOfMonth(prevMonth),
          prevEnd: AppDateUtils.endOfMonth(prevMonth),
        );
    }
  }

  Future<Map<int, int>> _sumExpensesByCategory(DateTime start, DateTime end) async {
    final sumCol = transactions.amountCents.sum();
    final query = selectOnly(transactions)
      ..addColumns([transactions.categoryId, sumCol])
      ..where(
        transactions.type.equals('expense') &
            transactions.deletedAt.isNull() &
            transactions.categoryId.isNotNull() &
            transactions.date.isBiggerOrEqualValue(start) &
            transactions.date.isSmallerOrEqualValue(end),
      )
      ..groupBy([transactions.categoryId]);

    final rows = await query.get();
    final map = <int, int>{};
    for (final r in rows) {
      final cid = r.read(transactions.categoryId);
      if (cid != null) {
        map[cid] = r.read(sumCol) ?? 0;
      }
    }
    return map;
  }

  Stream<List<BudgetWithCategory>> watchBudgetsWithProgress(DateTime monthDate) {
    return customSelect(
      'SELECT 1',
      readsFrom: {budgets, categories, transactions},
    ).watch().asyncMap((_) async {
      final budgetRows = await select(budgets).join([
        innerJoin(categories, categories.id.equalsExp(budgets.categoryId)),
      ]).get();

      if (budgetRows.isEmpty) return <BudgetWithCategory>[];

      // Cache SQL expense aggregations by window key so N budgets run only 1-2 queries total
      final spentCache = <String, Future<Map<int, int>>>{};
      Future<Map<int, int>> getSpentMap(DateTime s, DateTime e) {
        final key = '${s.millisecondsSinceEpoch}_${e.millisecondsSinceEpoch}';
        return spentCache.putIfAbsent(key, () => _sumExpensesByCategory(s, e));
      }

      final parsedItems = budgetRows.map((row) {
        final budget = row.readTable(budgets);
        final category = row.readTable(categories);
        final win = _resolveBudgetWindow(budget.period, monthDate);
        return (budget: budget, category: category, window: win);
      }).toList();

      // Trigger queries per distinct period window
      for (final item in parsedItems) {
        getSpentMap(item.window.start, item.window.end);
        if (item.budget.rolloverEnabled) {
          getSpentMap(item.window.prevStart, item.window.prevEnd);
        }
      }

      final List<BudgetWithCategory> result = [];
      for (final item in parsedItems) {
        final curMap = await getSpentMap(item.window.start, item.window.end);
        final spent = curMap[item.category.id] ?? 0;

        int rollover = 0;
        if (item.budget.rolloverEnabled) {
          final prevMap = await getSpentMap(item.window.prevStart, item.window.prevEnd);
          final prevSpent = prevMap[item.category.id] ?? 0;
          final unspent = item.budget.amountCents - prevSpent;
          if (unspent > 0) {
            rollover = unspent.clamp(0, item.budget.amountCents);
          }
        }

        result.add(BudgetWithCategory(
          budget: item.budget,
          category: item.category,
          spentCents: spent,
          rolloverCents: rollover,
        ));
      }

      return result;
    });
  }

  /// Fast single-category SQL budget progress check for post-save alert notifications
  Future<BudgetWithCategory?> getBudgetProgressForCategory(int categoryId, DateTime txDate) async {
    final row = await (select(budgets).join([
      innerJoin(categories, categories.id.equalsExp(budgets.categoryId)),
    ])..where(budgets.categoryId.equals(categoryId)))
        .getSingleOrNull();

    if (row == null) return null;

    final budget = row.readTable(budgets);
    final category = row.readTable(categories);
    final win = _resolveBudgetWindow(budget.period, txDate);

    Future<int> sumForWindow(DateTime start, DateTime end) async {
      final sumCol = transactions.amountCents.sum();
      final q = selectOnly(transactions)
        ..addColumns([sumCol])
        ..where(
          transactions.categoryId.equals(categoryId) &
              transactions.type.equals('expense') &
              transactions.deletedAt.isNull() &
              transactions.date.isBiggerOrEqualValue(start) &
              transactions.date.isSmallerOrEqualValue(end),
        );
      final res = await q.getSingle();
      return res.read(sumCol) ?? 0;
    }

    final spent = await sumForWindow(win.start, win.end);
    int rollover = 0;
    if (budget.rolloverEnabled) {
      final prevSpent = await sumForWindow(win.prevStart, win.prevEnd);
      final unspent = budget.amountCents - prevSpent;
      if (unspent > 0) {
        rollover = unspent.clamp(0, budget.amountCents);
      }
    }

    return BudgetWithCategory(
      budget: budget,
      category: category,
      spentCents: spent,
      rolloverCents: rollover,
    );
  }

  // --- Goals ---

  Stream<List<Goal>> watchAllGoals() => select(goals).watch();

  // --- Recurring Rules ---

  Stream<List<RecurringRule>> watchActiveRecurringRules() =>
      (select(recurringRules)..where((r) => r.isActive.equals(true))).watch();

  Future<List<RecurringRule>> getDueRecurringRules(DateTime now) {
    return (select(recurringRules)
          ..where((r) => r.isActive.equals(true) & r.nextRunDate.isSmallerOrEqualValue(now)))
        .get();
  }

  // --- Tags ---

  Stream<List<Tag>> watchAllTags() => select(tags).watch();

  Future<int> getOrCreateTag(String name) async {
    final clean = name.trim().toLowerCase();
    final existing = await (select(tags)..where((t) => t.name.equals(clean))).getSingleOrNull();
    if (existing != null) return existing.id;
    return into(tags).insert(TagsCompanion.insert(name: clean));
  }

  // --- Streak Queries ---

  Future<StreakStateData?> getStreakState() async {
    return (select(streakStates)..where((s) => s.id.equals(1))).getSingleOrNull();
  }

  Stream<StreakStateData?> watchStreakState() {
    return (select(streakStates)..where((s) => s.id.equals(1))).watchSingleOrNull();
  }

  Future<void> saveStreakState(StreakStatesCompanion state) async {
    await into(streakStates).insertOnConflictUpdate(state.copyWith(id: const Value(1)));
  }

  // --- Milestones Queries ---

  Future<List<String>> getAchievedMilestoneKeys() async {
    final rows = await select(milestonesAchieved).get();
    return rows.map((r) => r.milestoneKey).toList();
  }

  Stream<List<MilestoneAchieved>> watchAchievedMilestones() {
    return select(milestonesAchieved).watch();
  }

  Future<bool> markMilestoneAchieved(String key) async {
    try {
      await into(milestonesAchieved).insert(
        MilestonesAchievedCompanion.insert(
          milestoneKey: key,
          achievedAt: DateTime.now().toIso8601String(),
        ),
      );
      return true;
    } catch (_) {
      return false; // Already achieved
    }
  }

  // --- Subscriptions Queries ---

  Stream<List<RecurringRule>> watchActiveSubscriptions() {
    return (select(recurringRules)
          ..where((r) => r.isActive.equals(true) & r.isSubscription.equals(true))
          ..orderBy([(r) => OrderingTerm.desc(r.amountCents)]))
        .watch();
  }

  Future<List<RecurringRule>> getActiveSubscriptions() {
    return (select(recurringRules)
          ..where((r) => r.isActive.equals(true) & r.isSubscription.equals(true))
          ..orderBy([(r) => OrderingTerm.desc(r.amountCents)]))
        .get();
  }

  Future<int> toggleRecurringRuleActive(int id, bool isActive) {
    return (update(recurringRules)..where((r) => r.id.equals(id)))
        .write(RecurringRulesCompanion(
      isActive: Value(isActive),
      endDate: Value(isActive ? null : DateTime.now()),
    ));
  }

  // --- Loans / Dues & Debts ---

  Stream<List<Person>> watchAllPeople() => select(people).watch();

  Future<List<Person>> getAllPeople() => select(people).get();

  Future<int> insertPerson(PeopleCompanion person) =>
      into(people).insert(person);

  Future<int> updatePerson(int id, PeopleCompanion companion) =>
      (update(people)..where((p) => p.id.equals(id))).write(companion);

  Future<Map<int, int>> _getPaidAmountsByLoan() async {
    final rows = await customSelect(
      'SELECT loan_id, COALESCE(SUM(amount_cents), 0) AS paid FROM loan_payments GROUP BY loan_id',
      readsFrom: {loanPayments},
    ).get();
    return {
      for (final r in rows) r.read<int>('loan_id'): r.read<int>('paid'),
    };
  }

  /// Watches all loans (optionally filtered by settled status) joined with Person + Account + paid amount
  Stream<List<LoanWithDetails>> watchLoansWithDetails({bool? settled}) {
    return customSelect(
      'SELECT 1',
      readsFrom: {loans, people, accounts, loanPayments},
    ).watch().asyncMap((_) async {
      final query = select(loans).join([
        innerJoin(people, people.id.equalsExp(loans.personId)),
        innerJoin(accounts, accounts.id.equalsExp(loans.accountId)),
      ]);

      if (settled != null) {
        query.where(loans.isSettled.equals(settled));
      }

      query.orderBy([OrderingTerm.desc(loans.createdAt)]);

      final results = await Future.wait([
        query.get(),
        _getPaidAmountsByLoan(),
      ]);

      final rows = results[0] as List<TypedResult>;
      final paidMap = results[1] as Map<int, int>;

      return rows.map((row) {
        final loan = row.readTable(loans);
        return LoanWithDetails(
          loan: loan,
          person: row.readTable(people),
          account: row.readTable(accounts),
          paidAmountCents: paidMap[loan.id] ?? 0,
        );
      }).toList();
    });
  }

  /// Get a single loan with details
  Future<LoanWithDetails?> getLoanWithDetails(int loanId) async {
    final query = select(loans).join([
      innerJoin(people, people.id.equalsExp(loans.personId)),
      innerJoin(accounts, accounts.id.equalsExp(loans.accountId)),
    ])..where(loans.id.equals(loanId));

    final row = await query.getSingleOrNull();
    if (row == null) return null;

    final loan = row.readTable(loans);
    final person = row.readTable(people);
    final account = row.readTable(accounts);

    final paidRow = await customSelect(
      'SELECT COALESCE(SUM(amount_cents), 0) AS paid FROM loan_payments WHERE loan_id = ?',
      variables: [Variable.withInt(loan.id)],
      readsFrom: {loanPayments},
    ).getSingle();
    final paid = paidRow.read<int>('paid');

    return LoanWithDetails(
      loan: loan,
      person: person,
      account: account,
      paidAmountCents: paid,
    );
  }

  /// Watch payments for a specific loan
  Stream<List<LoanPayment>> watchLoanPayments(int loanId) {
    return (select(loanPayments)
          ..where((p) => p.loanId.equals(loanId))
          ..orderBy([(p) => OrderingTerm.desc(p.paidAt)]))
        .watch();
  }

  /// Insert a new loan and optionally create a corresponding transaction atomically
  Future<int> insertLoan(LoansCompanion loan, {bool createTransaction = true}) {
    return transaction(() async {
      final loanId = await into(loans).insert(loan);

      if (createTransaction) {
        final loanType = loan.type.value;
        final txType = loanType == 'lent' ? 'expense' : 'income';

        await into(transactions).insert(
          TransactionsCompanion.insert(
            accountId: loan.accountId.value,
            amountCents: loan.amountCents.value,
            type: txType,
            note: Value('Loan: ${loanType == 'lent' ? 'Money Given' : 'Money Received'}'),
            date: loan.createdAt.value,
          ),
        );
      }

      return loanId;
    });
  }

  /// Record a loan payment and create a corresponding transaction atomically
  Future<int> insertLoanPayment(LoanPaymentsCompanion payment, {bool createTransaction = true}) {
    return transaction(() async {
      final paymentId = await into(loanPayments).insert(payment);

      // Get the loan to determine transaction type
      final loan = await (select(loans)..where((l) => l.id.equals(payment.loanId.value))).getSingle();

      if (createTransaction) {
        // Create corresponding transaction (reverse of original: lent -> income when returned, borrowed -> expense when returning)
        final txType = loan.type == 'lent' ? 'income' : 'expense';
        final defaultNote = 'Loan repayment: ${loan.type == 'lent' ? 'Money Returned' : 'Debt Repaid'}';
        final txNote = payment.note.present && payment.note.value != null && payment.note.value!.isNotEmpty
            ? payment.note.value!
            : defaultNote;
        await into(transactions).insert(
          TransactionsCompanion.insert(
            accountId: payment.accountId.value,
            amountCents: payment.amountCents.value,
            type: txType,
            note: Value(txNote),
            date: payment.paidAt.value,
          ),
        );
      }

      // Check if fully paid -> auto-settle
      final paidRow = await customSelect(
        'SELECT COALESCE(SUM(amount_cents), 0) AS paid FROM loan_payments WHERE loan_id = ?',
        variables: [Variable.withInt(loan.id)],
        readsFrom: {loanPayments},
      ).getSingle();
      final totalPaid = paidRow.read<int>('paid');

      if (totalPaid >= loan.amountCents) {
        await (update(loans)..where((l) => l.id.equals(loan.id))).write(
          LoansCompanion(
            isSettled: const Value(true),
            settledAt: Value(DateTime.now()),
          ),
        );
      }

      return paymentId;
    });
  }

  /// Atomically records an expense paid by a friend and settles/reduces their loan to you
  Future<void> insertDuesDeductedExpense({
    required TransactionsCompanion expenseTx,
    required LoanPaymentsCompanion loanPayment,
  }) {
    return transaction(() async {
      await into(transactions).insert(expenseTx);
      await insertLoanPayment(loanPayment, createTransaction: true);
    });
  }

  /// Atomically records an expense you paid on a friend's behalf and reduces your borrowed debt to them
  Future<void> insertDebtRepaymentExpense({
    required TransactionsCompanion expenseTx,
    required LoanPaymentsCompanion loanPayment,
  }) {
    return transaction(() async {
      await into(transactions).insert(expenseTx);
      await insertLoanPayment(loanPayment, createTransaction: false);
    });
  }

  /// Manually settle a loan (e.g. forgiveness)
  Future<void> settleLoan(int loanId) async {
    await (update(loans)..where((l) => l.id.equals(loanId))).write(
      LoansCompanion(
        isSettled: const Value(true),
        settledAt: Value(DateTime.now()),
      ),
    );
  }

  /// Reopen a settled loan
  Future<void> reopenLoan(int loanId) async {
    await (update(loans)..where((l) => l.id.equals(loanId))).write(
      const LoansCompanion(
        isSettled: Value(false),
        settledAt: Value(null),
      ),
    );
  }

  /// Delete a loan and all its payments atomically
  Future<void> deleteLoan(int loanId) {
    return transaction(() async {
      await (delete(loanPayments)..where((p) => p.loanId.equals(loanId))).go();
      await (delete(loans)..where((l) => l.id.equals(loanId))).go();
    });
  }

  /// Get aggregated loan summary for dashboard (single-pass paid map, no N+1)
  Future<LoanSummary> getLoanSummary() async {
    final results = await Future.wait([
      (select(loans)..where((l) => l.isSettled.equals(false))).get(),
      _getPaidAmountsByLoan(),
    ]);

    final activeLoans = results[0] as List<Loan>;
    final paidMap = results[1] as Map<int, int>;

    int totalLent = 0, totalBorrowed = 0;
    int lentCount = 0, borrowedCount = 0;
    int overdueCount = 0;
    final now = DateTime.now();

    for (final loan in activeLoans) {
      final paid = paidMap[loan.id] ?? 0;
      final remaining = loan.amountCents - paid;

      if (loan.type == 'lent') {
        totalLent += remaining;
        lentCount++;
      } else {
        totalBorrowed += remaining;
        borrowedCount++;
      }

      if (loan.dueDate != null && now.isAfter(loan.dueDate!)) {
        overdueCount++;
      }
    }

    return LoanSummary(
      totalLentCents: totalLent,
      totalBorrowedCents: totalBorrowed,
      activeLentCount: lentCount,
      activeBorrowedCount: borrowedCount,
      overdueCount: overdueCount,
    );
  }

  /// Watch loan summary reactively across both loans and loan_payments
  Stream<LoanSummary> watchLoanSummary() {
    return customSelect(
      'SELECT 1',
      readsFrom: {loans, loanPayments},
    ).watch().asyncMap((_) => getLoanSummary());
  }

  /// Get loans with due dates needing reminders (no N+1)
  Future<List<LoanWithDetails>> getLoansNeedingReminder() async {
    final now = DateTime.now();
    final query = select(loans).join([
      innerJoin(people, people.id.equalsExp(loans.personId)),
      innerJoin(accounts, accounts.id.equalsExp(loans.accountId)),
    ])
      ..where(loans.isSettled.equals(false) &
          loans.dueDate.isNotNull() &
          loans.reminderOption.equals('none').not());

    final results = await Future.wait([
      query.get(),
      _getPaidAmountsByLoan(),
    ]);

    final activeLoans = results[0] as List<TypedResult>;
    final paidMap = results[1] as Map<int, int>;

    final List<LoanWithDetails> result = [];
    for (final row in activeLoans) {
      final loan = row.readTable(loans);
      final dueDate = loan.dueDate!;
      final reminderOffset = _getReminderOffset(loan.reminderOption);
      final reminderDate = dueDate.subtract(reminderOffset);

      if (now.isAfter(reminderDate) || now.isAtSameMomentAs(reminderDate)) {
        result.add(LoanWithDetails(
          loan: loan,
          person: row.readTable(people),
          account: row.readTable(accounts),
          paidAmountCents: paidMap[loan.id] ?? 0,
        ));
      }
    }
    return result;
  }

  Duration _getReminderOffset(String option) {
    switch (option) {
      case '1_day':
        return const Duration(days: 1);
      case '3_days':
        return const Duration(days: 3);
      case '1_week':
        return const Duration(days: 7);
      case '2_weeks':
        return const Duration(days: 14);
      case '1_month':
        return const Duration(days: 30);
      default:
        return Duration.zero;
    }
  }
}

