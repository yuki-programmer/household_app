import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import '../models/transaction.dart' as models;

class DatabaseHelper {
  static DatabaseHelper? _instance;
  static Database? _database;
  static bool _isInitialized = false;

  DatabaseHelper._();

  static DatabaseHelper get instance {
    _instance ??= DatabaseHelper._();
    return _instance!;
  }

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    try {
      // 一度だけ初期化を実行
      if (!_isInitialized && (Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
        _isInitialized = true;
      }

      final dbPath = await getDatabasesPath();
      final path = join(dbPath, 'household_app.db');
      
      debugPrint('Database path: $path');
      
      return await openDatabase(
        path,
        version: 3,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE transactions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              amount INTEGER NOT NULL,
              date TEXT NOT NULL
            )
          ''');
          
          await db.execute('''
            CREATE TABLE settings (
              id INTEGER PRIMARY KEY DEFAULT 1,
              default_monthly_budget INTEGER NULL,
              currency_code TEXT DEFAULT 'JPY',
              created_at TEXT DEFAULT CURRENT_TIMESTAMP
            )
          ''');
          
          await db.execute('''
            CREATE TABLE monthly_budgets (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              year INTEGER NOT NULL,
              month INTEGER NOT NULL,
              budget INTEGER NOT NULL,
              created_at TEXT DEFAULT CURRENT_TIMESTAMP,
              UNIQUE(year, month)
            )
          ''');
          
          debugPrint('Database tables created successfully');
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute('ALTER TABLE transactions DROP COLUMN category');
            await db.execute('ALTER TABLE transactions DROP COLUMN memo');
          }
          
          if (oldVersion < 3) {
            await db.execute('''
              CREATE TABLE settings (
                id INTEGER PRIMARY KEY DEFAULT 1,
                default_monthly_budget INTEGER NULL,
                currency_code TEXT DEFAULT 'JPY',
                created_at TEXT DEFAULT CURRENT_TIMESTAMP
              )
            ''');
            
            await db.execute('''
              CREATE TABLE monthly_budgets (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                year INTEGER NOT NULL,
                month INTEGER NOT NULL,
                budget INTEGER NOT NULL,
                created_at TEXT DEFAULT CURRENT_TIMESTAMP,
                UNIQUE(year, month)
              )
            ''');
            
            debugPrint('Budget tables created successfully');
          }
        },
        onOpen: (db) {
          debugPrint('Database opened successfully');
        },
      );
    } catch (e) {
      debugPrint('Error initializing database: $e');
      rethrow;
    }
  }

  Future<int> insertTransaction(models.Transaction transaction) async {
    try {
      final db = await database;
      final result = await db.insert('transactions', transaction.toMap());
      debugPrint('Transaction inserted with ID: $result');
      return result;
    } catch (e) {
      debugPrint('Error inserting transaction: $e');
      return 0;
    }
  }

  Future<List<models.Transaction>> getTransactions() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'transactions',
        orderBy: 'date DESC',
      );
      
      debugPrint('Retrieved ${maps.length} transactions');
      
      return List.generate(maps.length, (i) {
        return models.Transaction.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error getting transactions: $e');
      return [];
    }
  }

  Future<List<models.Transaction>> getTransactionsByMonth(int year, int month) async {
    try {
      final db = await database;
      final startDate = DateTime(year, month, 1).toIso8601String();
      final endDate = DateTime(year, month + 1, 1).toIso8601String();
      
      final List<Map<String, dynamic>> maps = await db.query(
        'transactions',
        where: 'date >= ? AND date < ?',
        whereArgs: [startDate, endDate],
        orderBy: 'date DESC',
      );
      
      return List.generate(maps.length, (i) {
        return models.Transaction.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error getting transactions by month: $e');
      return [];
    }
  }

  Future<int> updateTransaction(models.Transaction transaction) async {
    try {
      final db = await database;
      return await db.update(
        'transactions',
        transaction.toMap(),
        where: 'id = ?',
        whereArgs: [transaction.id],
      );
    } catch (e) {
      debugPrint('Error updating transaction: $e');
      return 0;
    }
  }

  Future<int> deleteTransaction(int id) async {
    try {
      final db = await database;
      return await db.delete(
        'transactions',
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      debugPrint('Error deleting transaction: $e');
      return 0;
    }
  }

  // Budget management methods
  Future<int?> getDefaultBudget() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        'settings',
        columns: ['default_monthly_budget'],
        where: 'id = ?',
        whereArgs: [1],
        limit: 1,
      );
      
      if (maps.isNotEmpty && maps.first['default_monthly_budget'] != null) {
        final budget = maps.first['default_monthly_budget'] as int;
        debugPrint('Retrieved default budget: $budget');
        return budget;
      }
      
      debugPrint('No default budget found');
      return null;
    } catch (e) {
      debugPrint('Error getting default budget: $e');
      return null;
    }
  }

  Future<void> setDefaultBudget(int budget) async {
    try {
      final db = await database;
      
      // Insert or update settings record
      await db.execute('''
        INSERT OR REPLACE INTO settings (id, default_monthly_budget)
        VALUES (1, ?)
      ''', [budget]);
      
      debugPrint('Default budget set to: $budget');
    } catch (e) {
      debugPrint('Error setting default budget: $e');
      rethrow;
    }
  }

  Future<int?> getMonthlyBudget(int year, int month) async {
    try {
      final db = await database;
      
      // First, try to get month-specific budget
      final List<Map<String, dynamic>> monthlyMaps = await db.query(
        'monthly_budgets',
        columns: ['budget'],
        where: 'year = ? AND month = ?',
        whereArgs: [year, month],
        limit: 1,
      );
      
      if (monthlyMaps.isNotEmpty) {
        final budget = monthlyMaps.first['budget'] as int;
        debugPrint('Retrieved monthly budget for $year-$month: $budget');
        return budget;
      }
      
      // If no month-specific budget, return default budget
      final defaultBudget = await getDefaultBudget();
      debugPrint('Using default budget for $year-$month: $defaultBudget');
      return defaultBudget;
    } catch (e) {
      debugPrint('Error getting monthly budget: $e');
      return null;
    }
  }

  Future<void> setMonthlyBudget(int year, int month, int budget) async {
    try {
      final db = await database;
      
      await db.execute('''
        INSERT OR REPLACE INTO monthly_budgets (year, month, budget)
        VALUES (?, ?, ?)
      ''', [year, month, budget]);
      
      debugPrint('Monthly budget set for $year-$month: $budget');
    } catch (e) {
      debugPrint('Error setting monthly budget: $e');
      rethrow;
    }
  }

  Future<void> deleteMonthlyBudget(int year, int month) async {
    try {
      final db = await database;
      
      await db.delete(
        'monthly_budgets',
        where: 'year = ? AND month = ?',
        whereArgs: [year, month],
      );
      
      debugPrint('Monthly budget deleted for $year-$month');
    } catch (e) {
      debugPrint('Error deleting monthly budget: $e');
      rethrow;
    }
  }

  Future<void> setDefaultBudgetWithPastProtection(int newBudget) async {
    try {
      final db = await database;
      final now = DateTime.now();
      
      // 現在のデフォルト予算を取得
      final currentDefaultBudget = await getDefaultBudget();
      
      if (currentDefaultBudget != null) {
        // 過去の月（現在月より前）で月別予算が設定されていない月を検索
        // 簡単な実装として、過去12か月分をチェック
        for (int i = 1; i <= 12; i++) {
          final pastDate = DateTime(now.year, now.month - i);
          
          // 該当月の月別予算が設定されているかチェック
          final existingBudgets = await db.query(
            'monthly_budgets',
            where: 'year = ? AND month = ?',
            whereArgs: [pastDate.year, pastDate.month],
            limit: 1,
          );
          
          // 月別予算が設定されていない場合、現在のデフォルト予算で固定
          if (existingBudgets.isEmpty) {
            await setMonthlyBudget(pastDate.year, pastDate.month, currentDefaultBudget);
            debugPrint('Protected past month ${pastDate.year}-${pastDate.month} with budget $currentDefaultBudget');
          }
        }
      }
      
      // 新しいデフォルト予算を設定
      await setDefaultBudget(newBudget);
      
      debugPrint('Default budget changed from $currentDefaultBudget to $newBudget with past protection');
    } catch (e) {
      debugPrint('Error setting default budget with past protection: $e');
      rethrow;
    }
  }
}