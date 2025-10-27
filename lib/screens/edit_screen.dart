import 'package:flutter/material.dart';
import '../models/transaction.dart' as models;
import '../services/database_helper.dart';

class EditScreen extends StatefulWidget {
  final models.Transaction transaction;

  const EditScreen({super.key, required this.transaction});

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.transaction.amount.toString();
    _selectedDate = widget.transaction.date;
  }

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

  Future<void> _updateTransaction() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      final updatedTransaction = widget.transaction.copyWith(
        amount: int.parse(_amountController.text),
        date: _selectedDate,
      );

      await DatabaseHelper.instance.updateTransaction(updatedTransaction);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('更新しました'),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true); // trueを返して更新を通知
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('更新に失敗しました: $e'),
          duration: const Duration(seconds: 3),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('支出の編集'),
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
              const SizedBox(height: 32),

              // 更新ボタン
              ElevatedButton.icon(
                onPressed: _updateTransaction,
                icon: const Icon(Icons.save),
                label: const Text('更新', style: TextStyle(fontSize: 18)),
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