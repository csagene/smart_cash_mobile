import 'package:flutter/foundation.dart';

import '../../domain/entities/balance.dart';
import '../../domain/usecases/get_balance.dart';

class HomeController extends ChangeNotifier {
  HomeController(this._getBalance);

  final GetBalance _getBalance;

  Balance? balance;
  bool isLoading = true;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      balance = await _getBalance();
    } catch (_) {
      errorMessage = 'Não foi possível carregar o saldo.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
