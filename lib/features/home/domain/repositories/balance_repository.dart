import '../entities/balance.dart';

abstract interface class BalanceRepository {
  Future<Balance> getBalance();
}
