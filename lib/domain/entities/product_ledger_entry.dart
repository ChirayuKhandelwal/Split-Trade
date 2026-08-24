class ProductLedgerEntry {
  final String id;
  final String description;
  final DateTime timestamp;
  final String reference;
  final int quantityChanged;
  final double amount;

  ProductLedgerEntry({
    required this.id,
    required this.description,
    required this.timestamp,
    required this.reference,
    required this.quantityChanged,
    required this.amount,
  });
}
