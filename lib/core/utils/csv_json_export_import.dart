import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import '../database/database.dart';

class CsvExportData {
  final String date;
  final String account;
  final String category;
  final String type;
  final double amount;
  final double fee;
  final String note;
  final String tags;

  CsvExportData({
    required this.date,
    required this.account,
    required this.category,
    required this.type,
    required this.amount,
    this.fee = 0.0,
    required this.note,
    required this.tags,
  });
}

class ImportResult {
  final int accountsCount;
  final int categoriesCount;
  final int transactionsCount;
  final String? detectedCurrencyCode;

  ImportResult({
    required this.accountsCount,
    required this.categoriesCount,
    required this.transactionsCount,
    this.detectedCurrencyCode,
  });
}

class CsvJsonExporter {
  /// Converts transaction list to standard CSV string
  static String transactionsToCsv(List<CsvExportData> items) {
    final List<List<dynamic>> rows = [
      ['Date', 'Account', 'Category', 'Type', 'Amount', 'Fee', 'Note', 'Tags']
    ];

    for (final item in items) {
      rows.add([
        item.date,
        item.account,
        item.category,
        item.type,
        item.amount.toStringAsFixed(2),
        item.fee > 0 ? item.fee.toStringAsFixed(2) : '',
        item.note,
        item.tags,
      ]);
    }

    return const ListToCsvConverter().convert(rows);
  }

  /// Exports full app data to a formatted JSON string for full local backup
  static String exportFullBackupJson({
    required List<Map<String, dynamic>> accounts,
    required List<Map<String, dynamic>> categories,
    required List<Map<String, dynamic>> transactions,
    required List<Map<String, dynamic>> budgets,
    required List<Map<String, dynamic>> goals,
    required List<Map<String, dynamic>> merchantRules,
    List<Map<String, dynamic>>? people,
    List<Map<String, dynamic>>? loans,
    List<Map<String, dynamic>>? loanPayments,
    List<Map<String, dynamic>>? recurringRules,
    List<Map<String, dynamic>>? tags,
    Map<String, dynamic>? streakState,
    List<Map<String, dynamic>>? milestones,
    String? currencyCode,
  }) {
    final payload = {
      'app': 'FinTrack',
      'version': '1.0.0',
      'currency': currencyCode ?? 'USD',
      'exported_at': DateTime.now().toIso8601String(),
      'accounts': accounts,
      'categories': categories,
      'transactions': transactions,
      'budgets': budgets,
      'goals': goals,
      'merchant_rules': merchantRules,
      'people': people ?? [],
      'loans': loans ?? [],
      'loan_payments': loanPayments ?? [],
      'recurring_rules': recurringRules ?? [],
      'tags': tags ?? [],
      'streak_state': streakState,
      'milestones': milestones ?? [],
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Safely reads file contents with automatic UTF-8 / UTF-16LE / UTF-16BE / Latin-1 encoding detection
  static Future<String> readFileWithAutoEncoding(dynamic fileOrBytes) async {
    List<int> bytes;
    if (fileOrBytes is List<int>) {
      bytes = fileOrBytes;
    } else {
      bytes = await (fileOrBytes as dynamic).readAsBytes() as List<int>;
    }
    return decodeBytesWithAutoEncoding(bytes);
  }

  /// Decodes raw bytes with BOM and null-byte detection for UTF-16 LE, UTF-16 BE, UTF-8, Latin-1
  static String decodeBytesWithAutoEncoding(List<int> bytes) {
    if (bytes.isEmpty) return '';

    // UTF-16 LE BOM: 0xFF 0xFE
    if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
      final buffer = StringBuffer();
      for (int i = 2; i + 1 < bytes.length; i += 2) {
        final charCode = bytes[i] | (bytes[i + 1] << 8);
        if (charCode != 0) buffer.writeCharCode(charCode);
      }
      return sanitizeJsonString(buffer.toString());
    }

    // UTF-16 BE BOM: 0xFE 0xFF
    if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
      final buffer = StringBuffer();
      for (int i = 2; i + 1 < bytes.length; i += 2) {
        final charCode = (bytes[i] << 8) | bytes[i + 1];
        if (charCode != 0) buffer.writeCharCode(charCode);
      }
      return sanitizeJsonString(buffer.toString());
    }

    // UTF-8 BOM: 0xEF 0xBB 0xBF
    if (bytes.length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF) {
      return sanitizeJsonString(utf8.decode(bytes.sublist(3), allowMalformed: true));
    }

    // UTF-16 LE without BOM (check if second byte is 0x00 and 4th byte is 0x00)
    if (bytes.length >= 4 && bytes[1] == 0x00 && bytes[3] == 0x00) {
      final buffer = StringBuffer();
      for (int i = 0; i + 1 < bytes.length; i += 2) {
        final charCode = bytes[i] | (bytes[i + 1] << 8);
        if (charCode != 0) buffer.writeCharCode(charCode);
      }
      return sanitizeJsonString(buffer.toString());
    }

    // UTF-16 BE without BOM (check if first byte is 0x00 and 3rd byte is 0x00)
    if (bytes.length >= 4 && bytes[0] == 0x00 && bytes[2] == 0x00) {
      final buffer = StringBuffer();
      for (int i = 0; i + 1 < bytes.length; i += 2) {
        final charCode = (bytes[i] << 8) | bytes[i + 1];
        if (charCode != 0) buffer.writeCharCode(charCode);
      }
      return sanitizeJsonString(buffer.toString());
    }

    // Standard UTF-8 with allowMalformed: true fallback to Latin-1
    try {
      final decoded = utf8.decode(bytes, allowMalformed: true);
      return sanitizeJsonString(decoded);
    } catch (_) {
      return sanitizeJsonString(latin1.decode(bytes));
    }
  }

  /// Sanitizes JSON text by stripping UTF-16 null bytes or BOMs
  static String sanitizeJsonString(String raw) {
    return raw
        .replaceAll('\uFEFF', '')
        .replaceAll('\uFFFE', '')
        .replaceAll('\u0000', '')
        .trim();
  }

  /// Parses and validates a JSON backup payload (FinTrack or external backup)
  static Map<String, dynamic>? parseBackupJson(String jsonString) {
    try {
      final clean = sanitizeJsonString(jsonString);
      final data = jsonDecode(clean);
      if (data is Map<String, dynamic>) {
        if (data['app'] == 'FinTrack' ||
            (data.containsKey('transactions') && data.containsKey('accounts'))) {
          return data;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Imports backup data into the SQLite database with UUID mapping and type resolution
  static Future<ImportResult> importBackupData({
    required AppDatabase db,
    required Map<String, dynamic> data,
  }) async {
    return await db.transaction(() async {
      int accountsCreated = 0;
      int categoriesCreated = 0;
      int transactionsCreated = 0;
      String? detectedCurrency;

      // Detect currency from payload or settings if present
      if (data['currency'] != null) {
        detectedCurrency = data['currency'].toString().toUpperCase();
      } else if (data['settings'] is List && (data['settings'] as List).isNotEmpty) {
        final s = (data['settings'] as List).first;
        if (s is Map && s['currency'] != null) {
          detectedCurrency = s['currency'].toString().toUpperCase();
        }
      }

      final isFinTrackNative = data['app'] == 'FinTrack';

      if (isFinTrackNative) {
        // 1. Native FinTrack Import
        final rawAccounts = data['accounts'] as List? ?? [];
        final rawCategories = data['categories'] as List? ?? [];
        final rawTransactions = data['transactions'] as List? ?? [];

        for (final a in rawAccounts) {
          if (a is Map<String, dynamic>) {
            await db.into(db.accounts).insertOnConflictUpdate(
                  AccountsCompanion.insert(
                    id: a['id'] is int ? Value(a['id']) : const Value.absent(),
                    name: a['name']?.toString() ?? 'Account',
                    type: a['type']?.toString() ?? 'bank',
                    initialBalanceCents: Value(a['initialBalanceCents'] ?? 0),
                    currency: Value(a['currency']?.toString() ?? 'USD'),
                    icon: Value(a['icon']?.toString() ?? 'account_balance'),
                    isArchived: Value(a['isArchived'] ?? false),
                  ),
                );
            accountsCreated++;
          }
        }

        for (final c in rawCategories) {
          if (c is Map<String, dynamic>) {
            await db.into(db.categories).insertOnConflictUpdate(
                  CategoriesCompanion.insert(
                    id: c['id'] is int ? Value(c['id']) : const Value.absent(),
                    name: c['name']?.toString() ?? 'Category',
                    type: c['type']?.toString() ?? 'expense',
                    colorValue: Value(c['colorValue'] ?? 0xFF10B981),
                    icon: Value(c['icon']?.toString() ?? 'category'),
                    parentId: Value(c['parentId'] is int ? c['parentId'] as int : null),
                    isDefault: Value(c['isDefault'] ?? false),
                  ),
                );
            categoriesCreated++;
          }
        }

        for (final t in rawTransactions) {
          if (t is Map<String, dynamic>) {
            final dateStr = t['date']?.toString();
            final dt = dateStr != null ? DateTime.tryParse(dateStr) ?? DateTime.now() : DateTime.now();
            final createdAtStr = t['createdAt']?.toString();
            final cdt = createdAtStr != null ? DateTime.tryParse(createdAtStr) ?? dt : dt;
            final deletedAtStr = t['deletedAt']?.toString();
            final ddt = deletedAtStr != null ? DateTime.tryParse(deletedAtStr) : null;

            await db.into(db.transactions).insertOnConflictUpdate(
                  TransactionsCompanion.insert(
                    id: t['id'] is int ? Value(t['id']) : const Value.absent(),
                    accountId: t['accountId'] ?? 1,
                    toAccountId: Value(t['toAccountId']),
                    categoryId: Value(t['categoryId']),
                    amountCents: t['amountCents'] ?? 0,
                    type: t['type']?.toString() ?? 'expense',
                    note: Value(t['note']?.toString() ?? ''),
                    tagIds: Value(t['tagIds']?.toString() ?? ''),
                    receiptPath: Value(t['receiptPath']?.toString()),
                    isRecurring: Value(t['isRecurring'] ?? false),
                    recurringId: Value(t['recurringId']),
                    feeCents: Value(t['feeCents'] ?? 0),
                    createdAt: Value(cdt),
                    deletedAt: Value(ddt),
                    date: dt,
                  ),
                );
            transactionsCreated++;
          }
        }

        // Restore budgets if present
        final rawBudgets = data['budgets'] as List? ?? [];
        for (final b in rawBudgets) {
          if (b is Map<String, dynamic> && b['categoryId'] != null) {
            final startDateStr = b['startDate']?.toString();
            final sdt = startDateStr != null ? DateTime.tryParse(startDateStr) ?? DateTime.now() : DateTime.now();
            await db.into(db.budgets).insertOnConflictUpdate(
                  BudgetsCompanion.insert(
                    id: b['id'] is int ? Value(b['id']) : const Value.absent(),
                    categoryId: b['categoryId'],
                    amountCents: b['amountCents'] ?? 0,
                    period: Value(b['period']?.toString() ?? 'monthly'),
                    startDate: sdt,
                    rolloverEnabled: Value(b['rolloverEnabled'] ?? false),
                  ),
                );
          }
        }

        // Restore goals if present
        final rawGoals = data['goals'] as List? ?? [];
        for (final g in rawGoals) {
          if (g is Map<String, dynamic> && g['name'] != null) {
            final targetDateStr = g['targetDate']?.toString();
            final tdt = targetDateStr != null ? DateTime.tryParse(targetDateStr) ?? DateTime.now() : DateTime.now();
            await db.into(db.goals).insertOnConflictUpdate(
                  GoalsCompanion.insert(
                    id: g['id'] is int ? Value(g['id']) : const Value.absent(),
                    name: g['name'].toString(),
                    targetAmountCents: g['targetAmountCents'] ?? 0,
                    currentAmountCents: Value(g['currentAmountCents'] ?? 0),
                    targetDate: tdt,
                    linkedAccountId: Value(g['linkedAccountId']),
                  ),
                );
          }
        }

        // Restore recurring rules & subscriptions if present
        final rawRecurringRules = data['recurring_rules'] as List? ?? [];
        for (final r in rawRecurringRules) {
          if (r is Map<String, dynamic> && r['accountId'] != null) {
            final nextRunStr = r['nextRunDate']?.toString();
            final ndt = nextRunStr != null ? DateTime.tryParse(nextRunStr) ?? DateTime.now() : DateTime.now();
            final endStr = r['endDate']?.toString();
            final edt = endStr != null ? DateTime.tryParse(endStr) : null;

            await db.into(db.recurringRules).insertOnConflictUpdate(
                  RecurringRulesCompanion.insert(
                    id: r['id'] is int ? Value(r['id']) : const Value.absent(),
                    accountId: r['accountId'],
                    categoryId: Value(r['categoryId']),
                    amountCents: r['amountCents'] ?? 0,
                    type: r['type']?.toString() ?? 'expense',
                    note: Value(r['note']?.toString() ?? ''),
                    frequency: r['frequency']?.toString() ?? 'monthly',
                    interval: Value(r['interval'] ?? 1),
                    nextRunDate: ndt,
                    endDate: Value(edt),
                    isActive: Value(r['isActive'] ?? true),
                    isSubscription: Value(r['isSubscription'] ?? false),
                  ),
                );
          }
        }

        // Restore merchant rules if present
        final rawRules = data['merchant_rules'] as List? ?? [];
        for (final r in rawRules) {
          final keyword = (r['keyword'] ?? r['pattern'])?.toString().trim();
          final catId = r['categoryId'];
          if (keyword != null && keyword.isNotEmpty && catId is int) {
            final existing = await (db.select(db.merchantRules)..where((tbl) => tbl.keyword.equals(keyword))).getSingleOrNull();
            if (existing != null) {
              await (db.update(db.merchantRules)..where((tbl) => tbl.id.equals(existing.id))).write(
                MerchantRulesCompanion(categoryId: Value(catId)),
              );
            } else {
              await db.into(db.merchantRules).insert(
                MerchantRulesCompanion.insert(
                  keyword: keyword,
                  categoryId: catId,
                ),
              );
            }
          }
        }

        // Restore tags if present
        final rawTags = data['tags'] as List? ?? [];
        for (final tg in rawTags) {
          if (tg is Map<String, dynamic> && tg['name'] != null) {
            final tagName = tg['name'].toString().trim();
            if (tagName.isNotEmpty) {
              final existingTag = await (db.select(db.tags)..where((tbl) => tbl.name.equals(tagName))).getSingleOrNull();
              if (existingTag == null) {
                await db.into(db.tags).insert(
                  TagsCompanion.insert(name: tagName),
                );
              }
            }
          }
        }

        // Restore people if present
        final rawPeople = data['people'] as List? ?? [];
        for (final p in rawPeople) {
          if (p is Map<String, dynamic> && p['name'] != null) {
            await db.into(db.people).insertOnConflictUpdate(
                  PeopleCompanion.insert(
                    id: p['id'] is int ? Value(p['id']) : const Value.absent(),
                    name: p['name'].toString(),
                    phone: Value(p['phone']?.toString()),
                  ),
                );
          }
        }

        // Restore loans if present
        final rawLoans = data['loans'] as List? ?? [];
        for (final l in rawLoans) {
          if (l is Map<String, dynamic> && l['personId'] != null && l['accountId'] != null) {
            final createdAtStr = l['createdAt']?.toString();
            final cdt = createdAtStr != null ? DateTime.tryParse(createdAtStr) ?? DateTime.now() : DateTime.now();
            final dueDateStr = l['dueDate']?.toString();
            final ddt = dueDateStr != null ? DateTime.tryParse(dueDateStr) : null;
            final settledAtStr = l['settledAt']?.toString();
            final sdt = settledAtStr != null ? DateTime.tryParse(settledAtStr) : null;

            await db.into(db.loans).insertOnConflictUpdate(
                  LoansCompanion.insert(
                    id: l['id'] is int ? Value(l['id']) : const Value.absent(),
                    personId: l['personId'],
                    type: l['type']?.toString() ?? 'lent',
                    amountCents: l['amountCents'] ?? 0,
                    accountId: l['accountId'],
                    createdAt: cdt,
                    dueDate: Value(ddt),
                    reminderOption: Value(l['reminderOption']?.toString() ?? 'none'),
                    note: Value(l['note']?.toString()),
                    isSettled: Value(l['isSettled'] ?? false),
                    settledAt: Value(sdt),
                  ),
                );
          }
        }

        // Restore loan payments if present
        final rawLoanPayments = data['loan_payments'] as List? ?? [];
        for (final lp in rawLoanPayments) {
          if (lp is Map<String, dynamic> && lp['loanId'] != null && lp['accountId'] != null) {
            final paidAtStr = lp['paidAt']?.toString();
            final pdt = paidAtStr != null ? DateTime.tryParse(paidAtStr) ?? DateTime.now() : DateTime.now();

            await db.into(db.loanPayments).insertOnConflictUpdate(
                  LoanPaymentsCompanion.insert(
                    id: lp['id'] is int ? Value(lp['id']) : const Value.absent(),
                    loanId: lp['loanId'],
                    amountCents: lp['amountCents'] ?? 0,
                    accountId: lp['accountId'],
                    paidAt: pdt,
                    note: Value(lp['note']?.toString()),
                  ),
                );
          }
        }

        // Restore streak state if present
        if (data['streak_state'] is Map<String, dynamic>) {
          final ss = data['streak_state'] as Map<String, dynamic>;
          await db.into(db.streakStates).insertOnConflictUpdate(
                StreakStatesCompanion.insert(
                  id: const Value(1),
                  currentStreak: Value(ss['currentStreak'] ?? 0),
                  longestStreak: Value(ss['longestStreak'] ?? 0),
                  lastLoggedDate: Value(ss['lastLoggedDate']?.toString()),
                  graceMissesUsed: Value(ss['graceMissesUsed'] ?? 0),
                  graceMissesMonth: Value(ss['graceMissesMonth']?.toString()),
                  freezeAvailable: Value(ss['freezeAvailable'] ?? 2),
                ),
              );
        }

        // Restore milestones achieved if present
        final rawMilestones = data['milestones'] as List? ?? [];
        for (final m in rawMilestones) {
          if (m is Map<String, dynamic> && m['milestoneKey'] != null) {
            final key = m['milestoneKey'].toString();
            final achievedAt = m['achievedAt']?.toString() ?? DateTime.now().toIso8601String();
            final existing = await (db.select(db.milestonesAchieved)..where((tbl) => tbl.milestoneKey.equals(key))).getSingleOrNull();
            if (existing == null) {
              await db.into(db.milestonesAchieved).insert(
                    MilestonesAchievedCompanion.insert(
                      id: m['id'] is int ? Value(m['id']) : const Value.absent(),
                      milestoneKey: key,
                      achievedAt: achievedAt,
                    ),
                  );
            }
          }
        }
      } else {
      // 2. External UUID-based Backup Import (e.g. Android MoneyManager / Ivy / Cashew)
      final accountUuidMap = <String, int>{};
      final categoryUuidMap = <String, int>{};

      final existingAccounts = await db.getAllAccounts();
      final existingCategories = await db.getCategories();

      // Accounts
      final rawAccounts = data['accounts'] as List? ?? [];
      for (final acc in rawAccounts) {
        if (acc is Map) {
          final uuid = acc['id']?.toString() ?? '';
          final name = acc['name']?.toString().trim() ?? 'Account';
          final currency = acc['currency']?.toString().toUpperCase() ?? detectedCurrency ?? 'BDT';
          detectedCurrency ??= currency;

          final lowerName = name.toLowerCase();
          final lowerIcon = (acc['icon'] ?? '').toString().toLowerCase();

          String accType = 'bank';
          String accIcon = 'account_balance';

          if (lowerName.contains('cash') || lowerIcon.contains('cash')) {
            accType = 'cash';
            accIcon = 'payments';
          } else if (lowerName.contains('bkash') ||
              lowerName.contains('nagad') ||
              lowerName.contains('rocket') ||
              lowerName.contains('upay') ||
              lowerName.contains('venmo') ||
              lowerIcon.contains('phone')) {
            accType = 'mobile_banking';
            accIcon = 'phone_android';
          } else if (lowerName.contains('card') ||
              lowerName.contains('credit') ||
              lowerIcon.contains('card')) {
            accType = 'card';
            accIcon = 'credit_card';
          }

          final match = existingAccounts.where((a) => a.name.toLowerCase() == lowerName).firstOrNull;

          if (match != null) {
            accountUuidMap[uuid] = match.id;
          } else {
            final newId = await db.into(db.accounts).insert(
                  AccountsCompanion.insert(
                    name: name,
                    type: accType,
                    currency: Value(currency),
                    icon: Value(accIcon),
                    initialBalanceCents: const Value(0),
                  ),
                );
            accountUuidMap[uuid] = newId;
            existingAccounts.add(Account(
              id: newId,
              name: name,
              type: accType,
              currency: currency,
              icon: accIcon,
              initialBalanceCents: 0,
              isArchived: false,
            ));
            accountsCreated++;
          }
        }
      }

      // Infer category types from transactions in external backup
      final rawTransactions = data['transactions'] as List? ?? [];
      final externalCatIncomeCount = <String, int>{};
      final externalCatExpenseCount = <String, int>{};
      for (final tx in rawTransactions) {
        if (tx is Map && tx['categoryId'] != null) {
          final cid = tx['categoryId'].toString();
          final rawType = (tx['type'] ?? 'EXPENSE').toString().toUpperCase();
          if (rawType == 'INCOME') {
            externalCatIncomeCount[cid] = (externalCatIncomeCount[cid] ?? 0) + 1;
          } else if (rawType == 'EXPENSE') {
            externalCatExpenseCount[cid] = (externalCatExpenseCount[cid] ?? 0) + 1;
          }
        }
      }

      // Categories
      final rawCategories = data['categories'] as List? ?? [];
      for (final cat in rawCategories) {
        if (cat is Map) {
          final uuid = cat['id']?.toString() ?? '';
          final name = cat['name']?.toString().trim() ?? 'Category';
          final lowerName = name.toLowerCase();
          final inferredType = (externalCatIncomeCount[uuid] ?? 0) > (externalCatExpenseCount[uuid] ?? 0)
              ? 'income'
              : 'expense';

          final colorRaw = cat['color'];
          int colorVal = 0xFF10B981;
          if (colorRaw is int) {
            colorVal = colorRaw < 0 ? (colorRaw & 0xFFFFFFFF) : colorRaw;
          }

          final rawIcon = (cat['icon'] ?? '').toString().toLowerCase();
          String mappedIcon = 'category';

          if (rawIcon.contains('food') || rawIcon.contains('drink') || lowerName.contains('food')) {
            mappedIcon = 'restaurant';
          } else if (rawIcon.contains('transport') || lowerName.contains('transport')) {
            mappedIcon = 'directions_car';
          } else if (rawIcon.contains('shop') || rawIcon.contains('cloth') || lowerName.contains('shopping')) {
            mappedIcon = 'shopping_bag';
          } else if (rawIcon.contains('bill') || rawIcon.contains('fee') || lowerName.contains('bill')) {
            mappedIcon = 'receipt_long';
          } else if (rawIcon.contains('house') || rawIcon.contains('home') || rawIcon.contains('room')) {
            mappedIcon = 'home';
          } else if (rawIcon.contains('edu') || lowerName.contains('education')) {
            mappedIcon = 'school';
          } else if (rawIcon.contains('loan') || lowerName.contains('loan')) {
            mappedIcon = 'account_balance';
          }

          final match = existingCategories.where((c) => c.name.toLowerCase() == lowerName).firstOrNull;

          if (match != null) {
            categoryUuidMap[uuid] = match.id;
          } else {
            final newId = await db.into(db.categories).insert(
                  CategoriesCompanion.insert(
                    name: name,
                    type: inferredType,
                    colorValue: Value(colorVal),
                    icon: Value(mappedIcon),
                    isDefault: const Value(false),
                  ),
                );
            categoryUuidMap[uuid] = newId;
            existingCategories.add(Category(
              id: newId,
              name: name,
              type: inferredType,
              colorValue: colorVal,
              icon: mappedIcon,
              isDefault: false,
            ));
            categoriesCreated++;
          }
        }
      }

      // Transactions
      final defaultAccountId = accountUuidMap.values.isNotEmpty
          ? accountUuidMap.values.first
          : (existingAccounts.isNotEmpty ? existingAccounts.first.id : 1);

      for (final tx in rawTransactions) {
        if (tx is Map) {
          final rawType = (tx['type'] ?? 'EXPENSE').toString().toUpperCase();
          String txType = 'expense';
          if (rawType == 'INCOME') {
            txType = 'income';
          } else if (rawType == 'TRANSFER') {
            txType = 'transfer';
          }

          final rawAmount = tx['amount'];
          double amountDouble = (rawAmount is num)
              ? rawAmount.toDouble()
              : (double.tryParse(rawAmount?.toString() ?? '') ?? 0.0);
          int amountCents = (amountDouble * 100).round();

          final rawDt = tx['dateTime'] ?? tx['date'];
          DateTime txDate = DateTime.now();
          if (rawDt is int) {
            txDate = DateTime.fromMillisecondsSinceEpoch(rawDt);
          } else if (rawDt is String) {
            final intParsed = int.tryParse(rawDt);
            txDate = intParsed != null
                ? DateTime.fromMillisecondsSinceEpoch(intParsed)
                : (DateTime.tryParse(rawDt) ?? DateTime.now());
          }

          final note = (tx['title'] ?? tx['note'] ?? '').toString().trim();
          final accId = accountUuidMap[tx['accountId']?.toString()] ?? defaultAccountId;
          final toAccId = tx['toAccountId'] != null ? accountUuidMap[tx['toAccountId']?.toString()] : null;
          final catId = tx['categoryId'] != null ? categoryUuidMap[tx['categoryId']?.toString()] : null;

          await db.into(db.transactions).insert(
                TransactionsCompanion.insert(
                  accountId: accId,
                  toAccountId: Value(toAccId),
                  categoryId: Value(catId),
                  amountCents: amountCents,
                  type: txType,
                  note: Value(note),
                  date: txDate,
                ),
              );
          transactionsCreated++;
        }
      }
    }

    return ImportResult(
      accountsCount: accountsCreated,
      categoriesCount: categoriesCreated,
      transactionsCount: transactionsCreated,
      detectedCurrencyCode: detectedCurrency,
    );
  });
}
}
