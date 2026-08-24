import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_ledger_entry.dart';

class ProductModel extends Product {
  ProductModel({
    required super.id,
    required super.name,
    required super.brand,
    required super.category,
    required super.purchasePrice,
    required super.sellingPrice,
    required super.currentStock,
    required super.minStockAlert,
    super.barcode,
  });

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      id: doc.id,
      name: data['name'] ?? '',
      brand: data['brand'] ?? '',
      category: data['category'] ?? '',
      purchasePrice: (data['purchasePrice'] ?? 0.0).toDouble(),
      sellingPrice: (data['sellingPrice'] ?? 0.0).toDouble(),
      currentStock: (data['currentStock'] ?? 0).toInt(),
      minStockAlert: (data['minStockAlert'] ?? 1).toInt(),
      barcode: data['barcode'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'brand': brand,
      'category': category,
      'purchasePrice': purchasePrice,
      'sellingPrice': sellingPrice,
      'currentStock': currentStock,
      'minStockAlert': minStockAlert,
      'barcode': barcode,
    };
  }
}

class ProductLedgerEntryModel extends ProductLedgerEntry {
  ProductLedgerEntryModel({
    required super.id,
    required super.description,
    required super.timestamp,
    required super.reference,
    required super.quantityChanged,
    required super.amount,
  });

  factory ProductLedgerEntryModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProductLedgerEntryModel(
      id: doc.id,
      description: data['description'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      reference: data['reference'] ?? '',
      quantityChanged: (data['quantityChanged'] ?? 0).toInt(),
      amount: (data['amount'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'description': description,
      'timestamp': Timestamp.fromDate(timestamp),
      'reference': reference,
      'quantityChanged': quantityChanged,
      'amount': amount,
    };
  }
}
