import 'package:flutter/foundation.dart';

@immutable
class Transaction {
  final int? id;
  final int amount;
  final DateTime date;

  const Transaction({
    this.id,
    required this.amount,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'amount': amount,
      'date': date.toIso8601String(),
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
      date: DateTime.parse(map['date'] as String),
    );
  }

  Transaction copyWith({
    int? id,
    int? amount,
    DateTime? date,
  }) {
    return Transaction(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      date: date ?? this.date,
    );
  }
}