import '../entities/product.dart';
import '../entities/product_ledger_entry.dart';

abstract class IInventoryRepository {
  Future<void> addProduct(Product product);
  Future<void> updateProduct(Product product);
  Future<List<Product>> getProducts();
  Future<void> updateStock(String productId, int newStock);
  Future<void> deleteProduct(String productId);
  Future<List<ProductLedgerEntry>> getLedger(String productId);
  
  Future<void> recordStockMovement({
    required String productId,
    required String productName,
    required int quantityChanged,
    required double unitPrice,
    required String reference,
    required String description,
    required DateTime timestamp,
  });

  Future<void> reverseStockMovement({
    required String productName,
    required int reverseQuantityChange,
    required String reference,
  });
}
