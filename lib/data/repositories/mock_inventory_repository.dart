import 'dart:async';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_ledger_entry.dart';
import '../../domain/repositories/i_inventory_repository.dart';

class MockInventoryRepository implements IInventoryRepository {
  final List<Product> _products = [
    Product(
      id: '1',
      name: 'Amstech air fryier',
      brand: 'Amstech',
      category: 'Air fryier',
      purchasePrice: 2000.0,
      sellingPrice: 2497.0,
      currentStock: 6,
      minStockAlert: 1,
    ),
    Product(
      id: '2',
      name: 'Apson Crysta 48" C/F',
      brand: 'Apson',
      category: 'Celling Fan',
      purchasePrice: 1000.0,
      sellingPrice: 1317.45,
      currentStock: 6,
      minStockAlert: 1,
    ),
    Product(
      id: '3',
      name: 'Apson Ikon 24" C/F',
      brand: 'Apson',
      category: 'Celling Fan',
      purchasePrice: 850.0,
      sellingPrice: 1088.68,
      currentStock: 8,
      minStockAlert: 1,
    ),
    Product(
      id: '4',
      name: 'Apson Ikon 48" C/F',
      brand: 'Apson',
      category: 'Celling Fan',
      purchasePrice: 900.0,
      sellingPrice: 1108.74,
      currentStock: 0, // Let's set one to 0 or low stock to test low stock filter
      minStockAlert: 1,
    ),
  ];

  @override
  Future<void> addProduct(Product product) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _products.insert(0, product);
  }

  @override
  Future<void> updateProduct(Product product) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      _products[index] = product;
    }
  }

  @override
  Future<List<Product>> getProducts() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.from(_products);
  }

  @override
  Future<void> updateStock(String productId, int newStock) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _products.indexWhere((p) => p.id == productId);
    if (index != -1) {
      _products[index] = _products[index].copyWith(currentStock: newStock);
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _products.removeWhere((p) => p.id == productId);
  }

  @override
  Future<List<ProductLedgerEntry>> getLedger(String productId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    // Provide some styled mock ledger items specifically matching the screenshots
    if (productId == '1') {
      return [
        ProductLedgerEntry(
          id: 'l1',
          description: 'Purchased from Shopzop',
          timestamp: DateTime(2026, 6, 17),
          reference: '2CPfd...',
          quantityChanged: 6,
          amount: 14980.80,
        ),
      ];
    } else {
      return [
        ProductLedgerEntry(
          id: 'l2',
          description: 'Initial Stock Entry',
          timestamp: DateTime(2026, 7, 10),
          reference: 'INIT-ENTRY',
          quantityChanged: 5,
          amount: 5000.0,
        ),
      ];
    }
  }

  @override
  Future<void> recordStockMovement({
    required String productId,
    required String productName,
    required int quantityChanged,
    required double unitPrice,
    required String reference,
    required String description,
    required DateTime timestamp,
  }) async {}

  @override
  Future<void> reverseStockMovement({
    required String productName,
    required int reverseQuantityChange,
    required String reference,
  }) async {}
}
