import 'package:flutter/material.dart';

class InputScreen extends StatelessWidget {
  const InputScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('支出の入力'),
      ),
      body: const Center(
        child: Text(
          '入力画面(開発中)',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}