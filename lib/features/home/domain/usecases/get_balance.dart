import '../entities/balance.dart';
import '../repositories/balance_repository.dart';

class GetBalance {
  const GetBalance(this.repository);

  final BalanceRepository repository;

  Future<Balance> call() => repository.getBalance();
}
