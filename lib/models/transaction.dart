import 'package:flutter/foundation.dart';

@immutable
class Transaction {
  final int? id;
  final int amount;
  final String category;
  final DateTime date;
  final String? memo;

  static const List<String> categories = [
    "食費",
    "交通費",
    "娯楽",
    "日用品",
    "その他"
  ];

  const Transaction({
    this.id,
    required this.amount,
    required this.category,
    required this.date,
    this.memo,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
      'memo': memo,
    };
    
    if (id != null) {
      map['id'] = id;
    }
    
    return map;
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'] as int?,
      amount: map['amount'] as int,
      category: map['category'] as String,
      date: DateTime.parse(map['date'] as String),
      memo: map['memo'] as String?,
    );
  }

  Transaction copyWith({
    int? id,
    int? amount,
    String? category,
    DateTime? date,
    String? memo,
  }) {
    return Transaction(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      memo: memo ?? this.memo,
    );
  }
}