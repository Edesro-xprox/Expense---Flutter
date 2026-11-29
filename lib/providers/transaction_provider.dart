import 'package:expense_managment/models/account.dart';
import 'package:expense_managment/models/category.dart';
import 'package:expense_managment/models/transaction.dart';
import 'package:expense_managment/services/database_helper.dart';
import 'package:flutter/material.dart';

class TransactionProvider with ChangeNotifier {
  List<Transaction> _transactions = [];
  List<Category> _categories = [];
  final DatabaseHelper _dbHelper = DatabaseHelper();

  List<Transaction> get transactions => _transactions;
  List<Category> get categories => _categories;

  Future<void> loadTransactions() async {
    _transactions = await _dbHelper.getTransactions();
    notifyListeners();
  }

  Future<void> loadCategories() async {
    _categories = await _dbHelper.getCategories();
    notifyListeners();
  }

  Future<void> addTransaction(Transaction transaction) async {
    final category = _categories.firstWhere((c) => c.id == transaction.categoryId);
    await _dbHelper.saveTransaction(transaction, category.type);
    await loadTransactions();
  }

  Future<void> updateTransaction(Transaction transaction) async {
    final category = _categories.firstWhere((c) => c.id == transaction.categoryId);
    await _dbHelper.saveTransaction(transaction, category.type);
    await loadTransactions();
  }

  Future<void> removeTransaction(String id) async {
    await _dbHelper.deleteTransaction(id);
    await loadTransactions();
  }

  String totalIncome() {
    return _transactions
        .where((t) => _categories.any((c) => c.id == t.categoryId && c.type == CategoryType.income))
        .fold(0.0, (sum, t) => sum + t.amount)
        .toStringAsFixed(2);
  }

  String totalExpense() {
    return _transactions
        .where((t) => t.isPaid && _categories.any((c) => c.id == t.categoryId && c.type == CategoryType.expense))
        .fold(0.0, (sum, t) => sum + t.amount)
        .toStringAsFixed(2);
  }
}
