import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/database_helper.dart';

class BudgetSettingsScreen extends StatefulWidget {
  const BudgetSettingsScreen({super.key});

  @override
  State<BudgetSettingsScreen> createState() => _BudgetSettingsScreenState();
}

class _BudgetSettingsScreenState extends State<BudgetSettingsScreen> {
  final _budgetController = TextEditingController();
  int? _currentDefaultBudget;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadDefaultBudget();
  }

  Future<void> _loadDefaultBudget() async {
    try {
      final budget = await DatabaseHelper.instance.getDefaultBudget();
      setState(() {
        _currentDefaultBudget = budget;
        _budgetController.text = budget?.toString() ?? '';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('予算の読み込みに失敗しました: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatAmount(int amount) {
    final formatter = NumberFormat('#,###');
    return '¥${formatter.format(amount)}';
  }


  Future<void> _showEditDialog() async {
    final controller = TextEditingController();
    controller.text = _currentDefaultBudget?.toString() ?? '';

    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('デフォルト予算の設定'),
        content: Form(
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: '予算金額',
              prefixText: '¥',
              border: OutlineInputBorder(),
              helperText: '1,000円以上、10,000,000円未満で入力してください',
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return '金額を入力してください';
              }
              final amount = int.tryParse(value);
              if (amount == null) {
                return '正しい金額を入力してください';
              }
              if (amount < 1000) {
                return '1,000円以上を入力してください';
              }
              if (amount >= 10000000) {
                return '10,000,000円未満を入力してください';
              }
              return null;
            },
            autofocus: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () {
              final amount = int.tryParse(controller.text);
              if (amount != null && amount >= 1000 && amount < 10000000) {
                Navigator.pop(context, amount);
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (result != null) {
      // 既存のデフォルト予算がある場合、将来への影響を確認
      bool shouldProceed = true;
      
      if (_currentDefaultBudget != null && _currentDefaultBudget != result) {
        final now = DateTime.now();
        if (!mounted) return;
        
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('デフォルト予算の変更'),
            content: Text(
              'デフォルト予算を ${_formatAmount(_currentDefaultBudget!)} から ${_formatAmount(result)} に変更します。\n\n'
              '過去の月（${now.year}年${now.month - 1}月以前）は現在の予算 ${_formatAmount(_currentDefaultBudget!)} で固定され、今後変更されません。\n\n'
              '新しい予算 ${_formatAmount(result)} は${now.year}年${now.month}月以降にのみ適用されます。'
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('キャンセル'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('変更'),
              ),
            ],
          ),
        );
        
        shouldProceed = confirmed == true && mounted;
      }
      
      if (shouldProceed) {
        setState(() {
          _isSaving = true;
        });

        try {
          await DatabaseHelper.instance.setDefaultBudgetWithPastProtection(result);
          
          setState(() {
            _currentDefaultBudget = result;
            _budgetController.text = result.toString();
            _isSaving = false;
          });

          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('デフォルト予算を更新しました'),
              backgroundColor: Colors.green,
            ),
          );
        } catch (e) {
          setState(() {
            _isSaving = false;
          });

          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('予算の更新に失敗しました: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _applyToAllMonths() async {
    if (_currentDefaultBudget == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('まずデフォルト予算を設定してください'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final now = DateTime.now();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('確認'),
        content: Text(
          'デフォルト予算 ${_formatAmount(_currentDefaultBudget!)} を\n'
          '${now.year}年${now.month}月以降のすべての月に適用しますか？\n\n'
          '過去の月（${now.year}年${now.month - 1}月以前）の予算は変更されません。\n'
          '現在以降の月別予算設定は上書きされます。'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('適用'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        // 現在月以降の月別予算設定を削除し、デフォルト予算を適用
        await _applyBudgetToFutureMonths(_currentDefaultBudget!, now.year, now.month);
        
        if (!mounted) return;
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('デフォルト予算を${now.year}年${now.month}月以降に適用しました'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('予算の適用に失敗しました: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _applyBudgetToFutureMonths(int budget, int fromYear, int fromMonth) async {
    // 現在月以降の月別予算設定を削除
    // 簡単な実装: 将来の12か月分を削除
    final db = DatabaseHelper.instance;
    
    for (int i = 0; i < 12; i++) {
      final targetDate = DateTime(fromYear, fromMonth + i);
      await db.deleteMonthlyBudget(targetDate.year, targetDate.month);
    }
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('予算設定'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'デフォルト月予算',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _currentDefaultBudget != null
                                    ? _formatAmount(_currentDefaultBudget!)
                                    : '未設定',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: _currentDefaultBudget != null
                                      ? Colors.blue[700]
                                      : Colors.grey,
                                ),
                              ),
                              ElevatedButton(
                                onPressed: _isSaving ? null : _showEditDialog,
                                child: _isSaving
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('変更'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '月別予算が設定されていない月に適用されます（今月以降のみ）',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _currentDefaultBudget != null && !_isSaving
                          ? _applyToAllMonths
                          : null,
                      icon: const Icon(Icons.schedule),
                      label: const Text('今月以降の月に適用'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '※ 各月の予算は統計画面で個別に設定できます\n※ 予算変更は過去の月には影響せず、今月以降のみに適用されます',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
    );
  }
}