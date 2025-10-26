import 'package:flutter/material.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('支出統計'),
      ),
      body: const Center(
        child: Text(
          '統計画面(開発中)',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}