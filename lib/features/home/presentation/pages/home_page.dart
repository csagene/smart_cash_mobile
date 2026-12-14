import 'package:flutter/material.dart';

import '../../data/repositories/balance_repository_impl.dart';
import '../../domain/usecases/get_balance.dart';
import '../controllers/home_controller.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeController _controller;

  @override
  void initState() {
    super.initState();
    const repository = BalanceRepositoryImpl();
    _controller = HomeController(const GetBalance(repository));
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Smart Cash'),
            actions: [
              IconButton(
                onPressed: () {},
                tooltip: 'Notificações',
                icon: const Icon(Icons.notifications_outlined),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Resumo financeiro',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Saldo disponível',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        if (_controller.isLoading)
                          const CircularProgressIndicator()
                        else if (_controller.errorMessage != null)
                          Text(_controller.errorMessage!)
                        else
                          Text(
                            '${_controller.balance!.available.toStringAsFixed(2)} '
                            '${_controller.balance!.currency}',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
