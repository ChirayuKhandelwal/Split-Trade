import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import '../../domain/entities/transaction.dart';

class TransactionModel extends Transaction {
  TransactionModel({
    super.id,
    required super.amount,
    required super.type,
    required super.timestamp,
    required super.description,
    required super.partnerId,
    super.docNumber,
    super.isCreditNote,
    super.partyName,
    super.partyPhone,
    super.itemName,
    super.quantity,
    super.unitPrice,
    super.paidAmount,
    super.orderStatus,
    super.items,
  });

  factory TransactionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TransactionModel(
      id: doc.id,
      amount: (data['amount'] ?? 0.0).toDouble(),
      type: TransactionType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => TransactionType.sale,
      ),
      timestamp: data['timestamp'] != null
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      description: data['description'] ?? '',
      partnerId: data['partner_id'] ?? '',
      docNumber: data['docNumber'] ?? '00',
      isCreditNote: data['isCreditNote'] ?? false,
      partyName: data['partyName'] ?? '',
      partyPhone: data['partyPhone'] ?? '',
      itemName: data['itemName'] ?? '',
      quantity: (data['quantity'] ?? 1).toInt(),
      unitPrice: (data['unitPrice'] ?? 0.0).toDouble(),
      paidAmount: (data['paidAmount'] ?? 0.0).toDouble(),
      orderStatus: data['orderStatus'] ?? 'COMPLETE',
      items: (data['items'] as List?)
              ?.map((item) => TransactionItem.fromMap(item as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'amount': amount,
      'type': type.name,
      'timestamp': Timestamp.fromDate(timestamp),
      'description': description,
      'partner_id': partnerId,
      'docNumber': docNumber,
      'isCreditNote': isCreditNote,
      'partyName': partyName,
      'partyPhone': partyPhone,
      'itemName': itemName,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'paidAmount': paidAmount,
      'orderStatus': orderStatus,
      'items': items.map((i) => i.toMap()).toList(),
    };
  }
}
