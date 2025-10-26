import 'package:flutter/material.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('支出履歴'),
      ),
      body: const Center(
        child: Text(
          '履歴画面(開発中)',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}