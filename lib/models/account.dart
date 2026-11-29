class Account {
  final String id;
  final String name;
  final double amount;

  const Account({
    required this.id,
    required this.name,
    required this.amount,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'amount': amount,
  };
}
