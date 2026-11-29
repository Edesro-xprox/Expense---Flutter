import 'package:expense_managment/models/category.dart';
import 'package:expense_managment/models/transaction.dart';
import 'package:expense_managment/providers/account_provider.dart';
import 'package:expense_managment/providers/category_provider.dart';
import 'package:expense_managment/providers/transaction_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class TransactionFormScreen extends StatefulWidget {
  final Transaction? transaction;
  final CategoryType categoryType;

  const TransactionFormScreen({
    super.key,
    this.transaction,
    required this.categoryType,
  });

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _selectedCategoryId;
  String? _selectedAccountId;
  bool _isPaid = false;

  @override
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    if (transaction != null) {
      _amountController.text = transaction.amount.toString();
      _descriptionController.text = transaction.description;
      _selectedCategoryId = transaction.categoryId;
      _selectedAccountId = transaction.accountId;
      _isPaid = transaction.isPaid;
    }
    Future.microtask(() async {
      await context.read<CategoryProvider>().loadCategories();
      await context.read<TransactionProvider>().loadCategories();
      await context.read<TransactionProvider>().loadTransactions();
      await context.read<AccountProvider>().loadAccounts();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>().categoriesByType(widget.categoryType);
    final accounts = context.watch<AccountProvider>().accounts;
    final colorScheme = Theme.of(context).colorScheme;

    if (_selectedCategoryId == null && categories.isNotEmpty) {
      _selectedCategoryId = categories.first.id;
    }
    if (_selectedAccountId == null && accounts.isNotEmpty) {
      _selectedAccountId = accounts.first.id;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.transaction == null ? 'Registrar transacción' : 'Editar transacción'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(labelText: 'Monto'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  final amount = double.tryParse((value ?? '').replaceAll(',', '.'));
                  if (amount == null || amount <= 0) return 'Ingrese un monto válido mayor a cero';
                  return null;
                },
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _descriptionController,
                maxLines: null,
                decoration: const InputDecoration(labelText: 'Descripción'),
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: categories.map((category) => DropdownMenuItem(
                  value: category.id,
                  child: Text(category.name),
                )).toList(),
                onChanged: (value) => setState(() => _selectedCategoryId = value),
                validator: (value) => value == null ? 'Seleccione una categoría' : null,
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: _selectedAccountId,
                decoration: const InputDecoration(labelText: 'Cuenta'),
                items: accounts.map((account) => DropdownMenuItem(
                  value: account.id,
                  child: Text('${account.name} · S/ ${account.amount.toStringAsFixed(2)}'),
                )).toList(),
                onChanged: (value) => setState(() => _selectedAccountId = value),
                validator: (value) => value == null ? 'Registre y seleccione una cuenta' : null,
              ),
              if (accounts.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Primero debe registrar una cuenta desde el menú Mis Cuentas.',
                    style: TextStyle(color: colorScheme.error),
                  ),
                ),
              const SizedBox(height: 10),
              if (widget.categoryType == CategoryType.expense)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pagado'),
                  value: _isPaid,
                  onChanged: (value) => setState(() => _isPaid = value),
                ),
              const SizedBox(height: 20),
              Center(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: const Text('Guardar'),
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    final transaction = Transaction(
                      id: widget.transaction?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                      amount: double.parse(_amountController.text.replaceAll(',', '.')),
                      description: _descriptionController.text.trim(),
                      categoryId: _selectedCategoryId!,
                      accountId: _selectedAccountId!,
                      date: widget.transaction?.date ?? DateTime.now(),
                      isPaid: widget.categoryType == CategoryType.expense ? _isPaid : true,
                    );
                    final provider = context.read<TransactionProvider>();
                    if (widget.transaction == null) {
                      await provider.addTransaction(transaction);
                    } else {
                      await provider.updateTransaction(transaction);
                    }
                    await context.read<AccountProvider>().loadAccounts();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(widget.transaction == null
                          ? 'Transacción registrada'
                          : 'Transacción actualizada')),
                    );
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
