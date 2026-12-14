import '../../domain/entities/balance.dart';
import '../../domain/repositories/balance_repository.dart';

class BalanceRepositoryImpl implements BalanceRepository {
  const BalanceRepositoryImpl();

  @override
  Future<Balance> getBalance() async {
    return const Balance(available: 1250.75, currency: 'MT');
  }
}
