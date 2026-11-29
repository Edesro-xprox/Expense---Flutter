import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import 'package:expense_managment/models/transaction.dart';
import 'package:expense_managment/models/category.dart';
import 'package:expense_managment/models/account.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), 'transactions.db');

    return openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE pdevcategory(
            id TEXT PRIMARY KEY,
            name TEXT,
            type TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE accounts(
            id TEXT PRIMARY KEY,
            name TEXT,
            amount REAL
          )
        ''');

        await db.execute('''
          CREATE TABLE pdevtransactions(
            id TEXT PRIMARY KEY,
            amount REAL,
            description TEXT,
            category_id TEXT,
            account_id TEXT,
            date TEXT,
            is_paid INTEGER DEFAULT 0,
            FOREIGN KEY(category_id) REFERENCES pdevcategory(id),
            FOREIGN KEY(account_id) REFERENCES accounts(id)
          )
        ''');

        await _insertDefaultCategories(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE pdevtransactions ADD COLUMN is_paid INTEGER DEFAULT 0',
          );
        }
        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE accounts(
              id TEXT PRIMARY KEY,
              name TEXT,
              amount REAL
            )
          ''');
          await db.execute(
            'ALTER TABLE pdevtransactions ADD COLUMN account_id TEXT',
          );
        }
      },
    );
  }

  List<Category> _defaultCategories() => [
    Category(id: DateTime.now().microsecondsSinceEpoch.toString(), name: 'Sueldo', type: CategoryType.income),
    Category(id: '${DateTime.now().microsecondsSinceEpoch + 1}', name: 'Venta', type: CategoryType.income),
    Category(id: '${DateTime.now().microsecondsSinceEpoch + 2}', name: 'Otros', type: CategoryType.income),
    Category(id: '${DateTime.now().microsecondsSinceEpoch + 3}', name: 'Transporte', type: CategoryType.expense),
    Category(id: '${DateTime.now().microsecondsSinceEpoch + 4}', name: 'Salud', type: CategoryType.expense),
    Category(id: '${DateTime.now().microsecondsSinceEpoch + 5}', name: 'Otros', type: CategoryType.expense),
  ];

  Future<void> _insertDefaultCategories(DatabaseExecutor db) async {
    for (final category in _defaultCategories()) {
      await db.insert(
        'pdevcategory',
        category.toMapCategory(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<void> insertTransaction(Transaction transaction, CategoryType type) async {
    await saveTransaction(transaction, type);
  }

  Future<void> saveTransaction(Transaction transaction, CategoryType type) async {
    final db = await database;
    await db.transaction((txn) async {
      final previousRows = await txn.query(
        'pdevtransactions',
        where: 'id = ?',
        whereArgs: [transaction.id],
        limit: 1,
      );

      if (previousRows.isNotEmpty) {
        final previous = previousRows.first;
        final previousImpact = await _transactionImpact(txn, previous);
        await _changeAccountAmount(
          txn,
          previous['account_id'] as String?,
          -previousImpact,
        );
      }

      await txn.insert(
        'pdevtransactions',
        transaction.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      final impact = type == CategoryType.income
          ? transaction.amount
          : (transaction.isPaid ? -transaction.amount : 0.0);
      await _changeAccountAmount(txn, transaction.accountId, impact);
    });
  }

  Future<double> _transactionImpact(
    TransactionExecutor txn,
    Map<String, Object?> row,
  ) async {
    final categoryRows = await txn.query(
      'pdevcategory',
      columns: ['type'],
      where: 'id = ?',
      whereArgs: [row['category_id']],
      limit: 1,
    );
    if (categoryRows.isEmpty) return 0;
    final amount = (row['amount'] as num?)?.toDouble() ?? 0;
    if (categoryRows.first['type'] == 'income') return amount;
    return row['is_paid'] == 1 ? -amount : 0;
  }

  Future<void> _changeAccountAmount(
    TransactionExecutor txn,
    String? accountId,
    double delta,
  ) async {
    if (accountId == null || delta == 0) return;
    await txn.rawUpdate(
      'UPDATE accounts SET amount = COALESCE(amount, 0) + ? WHERE id = ?',
      [delta, accountId],
    );
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'pdevtransactions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final row = rows.first;
      final impact = await _transactionImpact(txn, row);
      await _changeAccountAmount(txn, row['account_id'] as String?, -impact);
      await txn.delete('pdevtransactions', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<Transaction>> getTransactions() async {
    final db = await database;
    final maps = await db.query('pdevtransactions');
    return maps.map((row) => Transaction(
      id: row['id'] as String,
      amount: (row['amount'] as num).toDouble(),
      description: row['description'] as String? ?? '',
      categoryId: row['category_id'] as String,
      accountId: row['account_id'] as String?,
      date: DateTime.parse(row['date'] as String),
      isPaid: row['is_paid'] == 1,
    )).toList();
  }

  Future<void> saveAccount(Account account) async {
    final db = await database;
    await db.insert(
      'accounts',
      account.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Account>> getAccounts() async {
    final db = await database;
    final rows = await db.query('accounts', orderBy: 'name COLLATE NOCASE');
    return rows.map((row) => Account(
      id: row['id'] as String,
      name: row['name'] as String,
      amount: (row['amount'] as num?)?.toDouble() ?? 0,
    )).toList();
  }

  Future<bool> accountHasTransactions(String id) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM pdevtransactions WHERE account_id = ?',
      [id],
    );
    return (result.first['total'] as int? ?? 0) > 0;
  }

  Future<void> deleteAccount(String id) async {
    final db = await database;
    await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateCategory(Category category) async {
    final db = await database;
    await db.update(
      'pdevcategory',
      category.toMapCategory(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<void> insertCategory(Category category) async {
    final db = await database;
    await db.insert(
      'pdevcategory',
      category.toMapCategory(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Category>> getCategories() async {
    final db = await database;
    var rows = await db.query('pdevcategory');
    if (rows.isEmpty) {
      await _insertDefaultCategories(db);
      rows = await db.query('pdevcategory');
    }
    return rows.map((row) => Category(
      id: row['id'] as String,
      name: row['name'] as String,
      type: row['type'] == 'income' ? CategoryType.income : CategoryType.expense,
    )).toList();
  }

  Future<void> deleteCategory(String id) async {
    final db = await database;
    await db.delete('pdevcategory', where: 'id = ?', whereArgs: [id]);
  }
}
