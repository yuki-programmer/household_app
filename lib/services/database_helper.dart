import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/transaction.dart' as models;

class DatabaseHelper {
  static DatabaseHelper? _instance;
  static Database? _database;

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
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, 'household.db');
      
      return await openDatabase(
        path,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE transactions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              amount INTEGER NOT NULL,
              category TEXT NOT NULL,
              date TEXT NOT NULL,
              memo TEXT
            )
          ''');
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
      return await db.insert('transactions', transaction.toMap());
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
}