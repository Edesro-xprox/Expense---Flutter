import 'package:expense_managment/models/category.dart';
import 'package:expense_managment/models/expense_data.dart';
import 'package:expense_managment/models/transaction.dart';
import 'package:expense_managment/providers/category_provider.dart';
import 'package:expense_managment/providers/account_provider.dart';
import 'package:expense_managment/providers/transaction_provider.dart';
import 'package:expense_managment/widgets/expense_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  CategoryType _selectedType = CategoryType.expense;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      context.read<TransactionProvider>().loadTransactions();
      context.read<TransactionProvider>().loadCategories();
      context.read<CategoryProvider>().loadCategories();
      context.read<AccountProvider>().loadAccounts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final transactionProvider = context.watch<TransactionProvider>();
    final categoryProvider = context.watch<CategoryProvider>();
    final accountProvider = context.watch<AccountProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    final transactions = transactionProvider.transactions;

    final totalIncome = transactionProvider.totalIncome();
    final totalExpense = transactionProvider.totalExpense();
    
    final balance = (double.parse(totalIncome) - double.parse(totalExpense)).toStringAsFixed(2);

    final categoriesByType = categoryProvider.categoriesByType(_selectedType);
    final exInDataCurrent = categoriesByType
        .map(
          (category) => ExInData(
            category.name,
            transactions
                .where((t) => t.categoryId == category.id)
                .fold(0.0, (sum, t) => sum + t.amount),
          ),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Control Financiero'),
        surfaceTintColor: Colors.transparent
      ),
      drawer: Drawer(
        width: 200,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            SizedBox(
              height: 100,
              child: const DrawerHeader(
                decoration: BoxDecoration(color: Color(0xFF171A21)),
                child: Text('Menús', style: TextStyle(color: Color(0xFFE6EAF2), fontSize: 24)),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.category),
              title: const Text('Categorías'),
              onTap: () {
                Navigator.pushNamed(context, '/categories'); // Navegar a la pantalla de categorías
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet),
              title: const Text('Mis Cuentas'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/accounts');
              },
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: const Text('Transacciones'),
              onTap: () {
                Navigator.pushNamed(context, '/history');
              },
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Resumen',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Card(
                child: ListTile(
                  leading: Icon(Icons.arrow_upward_sharp, color: colorScheme.primary),
                  title: const Text('Ingresos'),
                  subtitle: Text('S/${accountProvider.totalAmount.toStringAsFixed(2)}'),
                  onTap: () {
                    Navigator.pushNamed(context, '/frmtransaction', arguments: {
                      'transaction': null,
                      'categoryType': CategoryType.income,
                    });
                  },
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: ListTile(
                  leading: Icon(Icons.arrow_downward_outlined, color: colorScheme.secondary),
                  title: const Text('Egresos'),
                  subtitle: Text('S/$totalExpense'),
                  onTap: () {
                    Navigator.pushNamed(context, '/frmtransaction', arguments: {
                      'transaction': null,
                      'categoryType': CategoryType.expense,
                    });
                  },
                ),
              ),
              const SizedBox(height: 20),
              const Text('Mis Cuentas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              SizedBox(
                height: 112,
                child: accountProvider.accounts.isEmpty
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Aún no tienes cuentas registradas',
                          style: TextStyle(color: colorScheme.onSurface.withOpacity(0.6))),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: accountProvider.accounts.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final account = accountProvider.accounts[index];
                          return SizedBox(
                            width: 190,
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(account.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                    Text('S/ ${account.amount.toStringAsFixed(2)}',
                                      style: TextStyle(color: colorScheme.primary, fontSize: 18,
                                        fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 20),
              Card(
                child: ListTile(
                  leading: Icon(Icons.account_balance_wallet_outlined, color: colorScheme.tertiary),
                  title: const Text('Saldo actual'),
                  subtitle: Text(
                    '\$$balance',
                    style: TextStyle(
                      color: double.parse(balance) >= 0 ? colorScheme.primary : colorScheme.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ExpenseChart(data: exInDataCurrent, type: _selectedType),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: RadioListTile<CategoryType>(
                      value: CategoryType.expense,
                      title: const Text('Egresos'),
                      groupValue: _selectedType,
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _selectedType = value);
                      },
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<CategoryType>(
                      value: CategoryType.income,
                      title: const Text('Ingresos'),
                      groupValue: _selectedType,
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _selectedType = value);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
