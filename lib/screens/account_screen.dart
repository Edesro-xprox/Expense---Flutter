import 'package:expense_managment/models/account.dart';
import 'package:expense_managment/providers/account_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<AccountProvider>().loadAccounts());
  }

  Future<void> _showAccountForm([Account? account]) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: account?.name ?? '');
    final amountController = TextEditingController(
      text: account == null ? '0.00' : account.amount.toStringAsFixed(2),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(account == null ? 'Agregar cuenta' : 'Configurar cuenta'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nombre de la cuenta'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Ingrese un nombre'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: amountController,
                decoration: const InputDecoration(labelText: 'Saldo inicial / disponible'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  final amount = double.tryParse((value ?? '').replaceAll(',', '.'));
                  if (amount == null || amount < 0) return 'Ingrese un monto válido';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      final amount = double.parse(amountController.text.replaceAll(',', '.'));
      await context.read<AccountProvider>().saveAccount(
        Account(
          id: account?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
          name: nameController.text.trim(),
          amount: amount,
        ),
      );
    }
    nameController.dispose();
    amountController.dispose();
  }

  Future<void> _deleteAccount(Account account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar cuenta'),
        content: Text('¿Deseas eliminar la cuenta "${account.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final deleted = await context.read<AccountProvider>().deleteAccount(account.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(deleted
            ? 'Cuenta eliminada'
            : 'No se puede eliminar: la cuenta tiene transacciones asociadas.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AccountProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis Cuentas')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAccountForm(),
        child: const Icon(Icons.add),
      ),
      body: provider.accounts.isEmpty
          ? Center(
              child: Text(
                'No hay cuentas registradas',
                style: TextStyle(color: colorScheme.onSurface.withOpacity(0.65)),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.accounts.length,
              itemBuilder: (context, index) {
                final account = provider.accounts[index];
                return Card(
                  child: ListTile(
                    leading: Icon(Icons.account_balance_wallet_outlined,
                        color: colorScheme.tertiary),
                    title: Text(account.name),
                    subtitle: Text('S/ ${account.amount.toStringAsFixed(2)}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Configurar',
                          icon: const Icon(Icons.edit),
                          onPressed: () => _showAccountForm(account),
                        ),
                        IconButton(
                          tooltip: 'Eliminar',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _deleteAccount(account),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
