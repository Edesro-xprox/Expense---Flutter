import 'package:expense_managment/models/account.dart';
import 'package:expense_managment/services/database_helper.dart';
import 'package:flutter/material.dart';

class AccountProvider with ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Account> _accounts = [];

  List<Account> get accounts => _accounts;

  double get totalAmount =>
      _accounts.fold(0.0, (total, account) => total + account.amount);

  Future<void> loadAccounts() async {
    _accounts = await _dbHelper.getAccounts();
    notifyListeners();
  }

  Future<void> saveAccount(Account account) async {
    await _dbHelper.saveAccount(account);
    await loadAccounts();
  }

  Future<bool> deleteAccount(String id) async {
    if (await _dbHelper.accountHasTransactions(id)) return false;
    await _dbHelper.deleteAccount(id);
    await loadAccounts();
    return true;
  }
}
