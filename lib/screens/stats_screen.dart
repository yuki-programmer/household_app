import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart' as models;
import '../services/database_helper.dart';
import 'input_screen.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  DateTime _selectedMonth = DateTime.now();

  void _changeMonth(int months) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + months,
      );
    });
  }

  Map<String, dynamic> _calculateStats(List<models.Transaction> transactions, int? budget) {
    if (transactions.isEmpty) {
      return {
        'total': 0,
        'count': 0,
        'average': 0,
        'max': 0,
        'min': 0,
        'budget': budget,
        'budgetRate': 0.0,
        'budgetDifference': budget ?? 0,
        'isOverBudget': false,
      };
    }

    final total = transactions.fold<int>(
      0,
      (sum, t) => sum + t.amount,
    );

    final amounts = transactions.map((t) => t.amount).toList();
    amounts.sort();

    final daysInMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
    ).day;

    double budgetRate = 0.0;
    int budgetDifference = 0;
    bool isOverBudget = false;

    if (budget != null && budget > 0) {
      budgetRate = (total / budget) * 100;
      budgetDifference = budget - total;
      isOverBudget = total > budget;
    }

    return {
      'total': total,
      'count': transactions.length,
      'average': total ~/ daysInMonth,
      'max': amounts.last,
      'min': amounts.first,
      'budget': budget,
      'budgetRate': budgetRate,
      'budgetDifference': budgetDifference,
      'isOverBudget': isOverBudget,
    };
  }

  String _formatAmount(int amount) {
    final formatter = NumberFormat('#,###');
    return '¥${formatter.format(amount)}';
  }

  String _formatMonth() {
    return DateFormat('yyyy年MM月').format(_selectedMonth);
  }

  Widget _buildMonthSelector(int? budget) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      color: Colors.blue[50],
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => _changeMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                _formatMonth(),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '予算: ${budget != null ? _formatAmount(budget) : '未設定'}',
                style: TextStyle(
                  fontSize: 16,
                  color: budget != null ? Colors.blue[700] : Colors.grey,
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => _showBudgetEditDialog(budget),
                child: const Text('編集'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTotalCard(Map<String, dynamic> stats) {
    final total = stats['total'] as int;
    final budget = stats['budget'] as int?;
    final budgetRate = stats['budgetRate'] as double;
    final isOverBudget = stats['isOverBudget'] as bool;
    final budgetDifference = stats['budgetDifference'] as int;

    Color getProgressColor() {
      if (budgetRate <= 70) return Colors.green;
      if (budgetRate <= 90) return Colors.orange;
      if (budgetRate <= 100) return Colors.red;
      return Colors.red[900]!;
    }

    return Card(
      margin: const EdgeInsets.all(16.0),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Text(
              '今月の支出',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _formatAmount(total),
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: Colors.red[700],
              ),
            ),
            if (budget != null) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: (budgetRate / 100).clamp(0.0, 1.0),
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation<Color>(getProgressColor()),
                minHeight: 8,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '予算達成率: ${budgetRate.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: getProgressColor(),
                    ),
                  ),
                  Text(
                    isOverBudget
                        ? '予算超過: ${_formatAmount(-budgetDifference)}'
                        : '残り: ${_formatAmount(budgetDifference)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isOverBudget ? Colors.red : Colors.green,
                    ),
                  ),
                ],
              ),
              if (isOverBudget) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.red[200]!),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.warning, color: Colors.red[700], size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '予算を超過しています',
                        style: TextStyle(
                          color: Colors.red[700],
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: Colors.blue),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid(Map<String, dynamic> stats) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _buildStatCard(
            '支出回数',
            '${stats['count']}回',
            Icons.receipt,
          ),
          _buildStatCard(
            '1日平均',
            _formatAmount(stats['average']),
            Icons.calendar_today,
          ),
          _buildStatCard(
            '最高額',
            _formatAmount(stats['max']),
            Icons.arrow_upward,
          ),
          _buildStatCard(
            '最低額',
            _formatAmount(stats['min']),
            Icons.arrow_downward,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.info_outline,
            size: 80,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            'この月のデータがありません',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const InputScreen(),
                ),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('支出を入力する'),
          ),
        ],
      ),
    );
  }

  Future<void> _showBudgetEditDialog(int? currentBudget) async {
    final controller = TextEditingController();
    controller.text = currentBudget?.toString() ?? '';

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${_formatMonth()}の予算設定'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '予算金額',
                prefixText: '¥',
                border: OutlineInputBorder(),
                helperText: '1,000円以上で入力してください',
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            if (currentBudget != null)
              TextButton(
                onPressed: () {
                  Navigator.pop(context, {'action': 'delete'});
                },
                style: TextButton.styleFrom(foregroundColor: Colors.orange),
                child: const Text('デフォルトに戻す'),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () {
              final amount = int.tryParse(controller.text);
              if (amount != null && amount >= 1000) {
                Navigator.pop(context, {'action': 'save', 'budget': amount});
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        if (result['action'] == 'delete') {
          await DatabaseHelper.instance.deleteMonthlyBudget(
            _selectedMonth.year,
            _selectedMonth.month,
          );
          
          if (!mounted) return;
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('月別予算を削除しました（デフォルト予算を使用）'),
              backgroundColor: Colors.green,
            ),
          );
        } else if (result['action'] == 'save') {
          await DatabaseHelper.instance.setMonthlyBudget(
            _selectedMonth.year,
            _selectedMonth.month,
            result['budget'] as int,
          );
          
          if (!mounted) return;
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('予算を設定しました'),
              backgroundColor: Colors.green,
            ),
          );
        }
        
        setState(() {}); // Refresh the display
      } catch (e) {
        if (!mounted) return;
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('予算の設定に失敗しました: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildStatsView(Map<String, dynamic> stats, List<models.Transaction> transactions) {
    return Column(
      children: [
        _buildTotalCard(stats),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildStatsGrid(stats),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<Map<String, dynamic>> _loadData() async {
    final transactions = await DatabaseHelper.instance.getTransactionsByMonth(
      _selectedMonth.year,
      _selectedMonth.month,
    );
    
    final budget = await DatabaseHelper.instance.getMonthlyBudget(
      _selectedMonth.year,
      _selectedMonth.month,
    );
    
    return {
      'transactions': transactions,
      'budget': budget,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('支出統計'),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
          future: _loadData(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Column(
                children: [
                  _buildMonthSelector(null),
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              );
            }

            if (snapshot.hasError) {
              return Column(
                children: [
                  _buildMonthSelector(null),
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 60,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'エラーが発生しました\n${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }

            final data = snapshot.data!;
            final transactions = data['transactions'] as List<models.Transaction>;
            final budget = data['budget'] as int?;

            return Column(
              children: [
                _buildMonthSelector(budget),
                Expanded(
                  child: transactions.isEmpty
                      ? _buildEmptyState()
                      : _buildStatsView(
                          _calculateStats(transactions, budget),
                          transactions,
                        ),
                ),
              ],
            );
          },
        ),
    );
  }
}