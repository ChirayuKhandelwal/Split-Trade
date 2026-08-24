enum TransactionType { sale, purchase, expense }

class TransactionItem {
  final String productName;
  final int quantity;
  final double unitPrice;

  TransactionItem({
    required this.productName,
    required this.quantity,
    required this.unitPrice,
  });

  double get total => quantity * unitPrice;

  Map<String, dynamic> toMap() {
    return {
      'productName': productName,
      'quantity': quantity,
      'unitPrice': unitPrice,
    };
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      productName: map['productName']?.toString() ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class Transaction {
  final String? id;
  final double amount;
  final TransactionType type;
  final DateTime timestamp;
  final String description;
  final String partnerId;

  // Detailed document fields
  final String docNumber;
  final bool isCreditNote;
  final String partyName;
  final String partyPhone;
  final String itemName;
  final int quantity;
  final double unitPrice;
  final double paidAmount;
  final String orderStatus;
  final List<TransactionItem> items;

  Transaction({
    this.id,
    required this.amount,
    required this.type,
    required this.timestamp,
    required this.description,
    required this.partnerId,
    this.docNumber = '00',
    this.isCreditNote = false,
    this.partyName = '',
    this.partyPhone = '',
    this.itemName = '',
    this.quantity = 1,
    this.unitPrice = 0.0,
    this.paidAmount = 0.0,
    this.orderStatus = 'COMPLETE',
    this.items = const [],
  });

  double get remainingCreditAmount => amount - paidAmount;
  bool get isPaid => paidAmount >= amount;
  bool get isPartial => paidAmount > 0 && paidAmount < amount;
  bool get isCredit => paidAmount == 0;

  String get paymentStatus {
    if (paidAmount >= amount) return 'PAID';
    if (paidAmount > 0) return 'PARTIAL';
    return 'CREDIT';
  }

  List<TransactionItem> get displayItems {
    if (items.isNotEmpty) return items;
    if (itemName.isNotEmpty) {
      return [
        TransactionItem(
          productName: itemName,
          quantity: quantity > 0 ? quantity : 1,
          unitPrice: unitPrice > 0 ? unitPrice : amount,
        )
      ];
    }
    return [];
  }
}
