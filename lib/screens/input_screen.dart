import 'package:flutter/material.dart';
import '../models/transaction.dart' as models;
import '../services/database_helper.dart';

class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _memoController = TextEditingController();
  String _selectedCategory = '食費';
  DateTime _selectedDate = DateTime.now();

  final Map<String, IconData> _categoryIcons = {
    '食費': Icons.restaurant,
    '交通費': Icons.train,
    '娯楽': Icons.movie,
    '日用品': Icons.shopping_bag,
    'その他': Icons.more_horiz,
  };

  String _formattedDate() {
    return '${_selectedDate.year}年${_selectedDate.month}月${_selectedDate.day}日';
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      final transaction = models.Transaction(
        amount: int.parse(_amountController.text),
        category: _selectedCategory,
        date: _selectedDate,
        memo: _memoController.text.isEmpty ? null : _memoController.text,
      );

      await DatabaseHelper.instance.insertTransaction(transaction);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('保存しました'),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.green,
        ),
      );

      // フォームクリア
      _amountController.clear();
      _memoController.clear();
      setState(() {
        _selectedCategory = models.Transaction.categories[0];
        _selectedDate = DateTime.now();
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('保存に失敗しました: $e'),
          duration: const Duration(seconds: 3),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('支出の入力'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            children: [
              // 金額入力
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '金額',
                  prefixText: '¥',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '金額を入力してください';
                  }
                  final amount = int.tryParse(value);
                  if (amount == null) {
                    return '正しい金額を入力してください';
                  }
                  if (amount <= 0) {
                    return '1円以上を入力してください';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // カテゴリ選択
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'カテゴリ',
                  border: OutlineInputBorder(),
                ),
                items: models.Transaction.categories.map((String category) {
                  return DropdownMenuItem<String>(
                    value: category,
                    child: Row(
                      children: [
                        Icon(_categoryIcons[category], size: 20),
                        const SizedBox(width: 8),
                        Text(category),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _selectedCategory = newValue;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // 日付選択
              TextFormField(
                readOnly: true,
                initialValue: _formattedDate(),
                decoration: const InputDecoration(
                  labelText: '日付',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                onTap: () => _selectDate(context),
              ),
              const SizedBox(height: 16),

              // メモ入力
              TextField(
                controller: _memoController,
                maxLines: 1,
                decoration: const InputDecoration(
                  labelText: 'メモ (任意)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 32),

              // 保存ボタン
              ElevatedButton.icon(
                onPressed: _saveTransaction,
                icon: const Icon(Icons.save),
                label: const Text('保存', style: TextStyle(fontSize: 18)),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}