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

  Map<String, dynamic> _calculateStats(List<models.Transaction> transactions) {
    if (transactions.isEmpty) {
      return {
        'total': 0,
        'count': 0,
        'average': 0,
        'max': 0,
        'min': 0,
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

    return {
      'total': total,
      'count': transactions.length,
      'average': total ~/ daysInMonth,
      'max': amounts.last,
      'min': amounts.first,
    };
  }

  String _formatAmount(int amount) {
    final formatter = NumberFormat('#,###');
    return '¥${formatter.format(amount)}';
  }

  String _formatMonth() {
    return DateFormat('yyyy年MM月').format(_selectedMonth);
  }

  Widget _buildMonthSelector() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      color: Colors.blue[50],
      child: Row(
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
    );
  }

  Widget _buildTotalCard(int total) {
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

  Widget _buildStatsView(Map<String, dynamic> stats, List<models.Transaction> transactions) {
    return Column(
      children: [
        _buildTotalCard(stats['total']),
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

  Future<List<models.Transaction>> _loadTransactions() async {
    return await DatabaseHelper.instance.getTransactionsByMonth(
      _selectedMonth.year,
      _selectedMonth.month,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('支出統計'),
      ),
      body: Column(
        children: [
          _buildMonthSelector(),
          Expanded(
            child: FutureBuilder<List<models.Transaction>>(
              future: _loadTransactions(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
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
                  );
                }

                final transactions = snapshot.data ?? [];

                if (transactions.isEmpty) {
                  return _buildEmptyState();
                }

                final stats = _calculateStats(transactions);

                return _buildStatsView(stats, transactions);
              },
            ),
          ),
        ],
      ),
    );
  }
}