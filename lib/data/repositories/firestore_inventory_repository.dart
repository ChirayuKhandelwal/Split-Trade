import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_ledger_entry.dart';
import '../../domain/repositories/i_inventory_repository.dart';
import '../models/product_model.dart';

class FirestoreInventoryRepository implements IInventoryRepository {
  final FirebaseFirestore _firestore;

  FirestoreInventoryRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _products => _firestore.collection('products');

  String _normalize(String input) => input.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  @override
  Future<void> addProduct(Product product) async {
    final docRef = _products.doc(product.id);
    final model = ProductModel(
      id: product.id,
      name: product.name,
      brand: product.brand,
      category: product.category,
      purchasePrice: product.purchasePrice,
      sellingPrice: product.sellingPrice,
      currentStock: product.currentStock,
      minStockAlert: product.minStockAlert,
      barcode: product.barcode,
    );

    // Save product with 5s timeout
    await docRef.set(model.toFirestore()).timeout(const Duration(seconds: 5));

    // Create an initial stock ledger entry if currentStock > 0
    if (product.currentStock > 0) {
      final ledgerRef = docRef.collection('ledger');
      final entry = ProductLedgerEntryModel(
        id: 'init_stock',
        description: 'Initial Stock Entry',
        timestamp: DateTime.now(),
        reference: 'INIT-ENTRY',
        quantityChanged: product.currentStock,
        amount: product.purchasePrice * product.currentStock,
      );
      await ledgerRef.add(entry.toFirestore()).timeout(const Duration(seconds: 5));
    }
  }

  @override
  Future<void> updateProduct(Product product) async {
    final docRef = _products.doc(product.id);
    final model = ProductModel(
      id: product.id,
      name: product.name,
      brand: product.brand,
      category: product.category,
      purchasePrice: product.purchasePrice,
      sellingPrice: product.sellingPrice,
      currentStock: product.currentStock,
      minStockAlert: product.minStockAlert,
      barcode: product.barcode,
    );
    await docRef.set(model.toFirestore(), SetOptions(merge: true)).timeout(const Duration(seconds: 5));
  }

  @override
  Future<List<Product>> getProducts() async {
    final snapshot = await _products.get().timeout(const Duration(seconds: 5));
    return snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();
  }

  @override
  Future<void> updateStock(String productId, int newStock) async {
    final docRef = _products.doc(productId);
    final docSnap = await docRef.get().timeout(const Duration(seconds: 5));
    if (!docSnap.exists) return;

    final oldProduct = ProductModel.fromFirestore(docSnap);
    final diff = newStock - oldProduct.currentStock;

    if (diff == 0) return;

    // Update stock in products
    await docRef.update({'currentStock': newStock}).timeout(const Duration(seconds: 5));

    // Record in ledger
    final ledgerRef = docRef.collection('ledger');
    final entry = ProductLedgerEntryModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      description: diff > 0 ? 'Stock Purchase' : 'Stock Sale',
      timestamp: DateTime.now(),
      reference: 'STOCK-ADJUST',
      quantityChanged: diff,
      amount: diff > 0 ? (oldProduct.purchasePrice * diff) : (oldProduct.sellingPrice * diff.abs()),
    );
    await ledgerRef.add(entry.toFirestore()).timeout(const Duration(seconds: 5));
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await _products.doc(productId).delete().timeout(const Duration(seconds: 5));
  }

  @override
  Future<List<ProductLedgerEntry>> getLedger(String productId) async {
    if (productId.isNotEmpty) {
      final docRef = _products.doc(productId);
      final docSnap = await docRef.get().timeout(const Duration(seconds: 5));

      if (docSnap.exists) {
        final snapshot = await docRef
            .collection('ledger')
            .orderBy('timestamp', descending: true)
            .get()
            .timeout(const Duration(seconds: 5));
        return snapshot.docs.map((doc) => ProductLedgerEntryModel.fromFirestore(doc)).toList();
      }
    }

    // Fallback: search product by name matching
    final querySnap = await _products.get().timeout(const Duration(seconds: 5));
    final targetNorm = _normalize(productId);

    for (var d in querySnap.docs) {
      final m = ProductModel.fromFirestore(d);
      if (_normalize(m.name) == targetNorm || d.id == productId) {
        final snapshot = await d.reference
            .collection('ledger')
            .orderBy('timestamp', descending: true)
            .get()
            .timeout(const Duration(seconds: 5));
        return snapshot.docs.map((doc) => ProductLedgerEntryModel.fromFirestore(doc)).toList();
      }
    }

    return [];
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
  }) async {
    String cleanName = productName.replaceAll(RegExp(r'\s*\(\+\d+\s*items?\)', caseSensitive: false), '').trim();
    if (cleanName.isEmpty) return;

    String targetId = productId;
    DocumentReference? targetDoc;
    ProductModel? existingModel;

    if (targetId.isNotEmpty) {
      final docSnap = await _products.doc(targetId).get().timeout(const Duration(seconds: 5));
      if (docSnap.exists) {
        targetDoc = _products.doc(targetId);
        existingModel = ProductModel.fromFirestore(docSnap);
      }
    }

    if (targetDoc == null) {
      // Find product by normalized name match
      final querySnap = await _products.get().timeout(const Duration(seconds: 5));
      final normCleanName = _normalize(cleanName);

      for (var d in querySnap.docs) {
        final m = ProductModel.fromFirestore(d);
        if (_normalize(m.name) == normCleanName) {
          targetId = d.id;
          targetDoc = d.reference;
          existingModel = m;
          break;
        }
      }
    }

    if (targetDoc == null || existingModel == null) {
      // Product doesn't exist yet! Auto-create product document
      targetDoc = _products.doc(targetId.isNotEmpty ? targetId : DateTime.now().millisecondsSinceEpoch.toString());
      targetId = targetDoc.id;
      final initialStock = quantityChanged > 0 ? quantityChanged : 0;
      existingModel = ProductModel(
        id: targetId,
        name: cleanName,
        brand: 'General',
        category: 'General',
        purchasePrice: unitPrice,
        sellingPrice: unitPrice,
        currentStock: initialStock,
        minStockAlert: 5,
      );
      await targetDoc.set(existingModel.toFirestore()).timeout(const Duration(seconds: 5));

      final ledgerRef = targetDoc.collection('ledger');
      final refStr = reference.isNotEmpty ? reference : 'DOC-ENTRY';
      final entry = ProductLedgerEntryModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        description: description,
        timestamp: timestamp,
        reference: refStr,
        quantityChanged: quantityChanged,
        amount: (unitPrice * quantityChanged.abs()),
      );
      await ledgerRef.add(entry.toFirestore()).timeout(const Duration(seconds: 5));
    } else {
      // Existing product: check if ledger entry for this reference ALREADY exists!
      final refStr = reference.isNotEmpty ? reference : 'DOC-ENTRY';
      final ledgerRef = targetDoc.collection('ledger');
      final ledgerSnap = await ledgerRef.get().timeout(const Duration(seconds: 5));

      DocumentSnapshot? existingEntryDoc;
      int oldQty = 0;

      for (var doc in ledgerSnap.docs) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data != null && data['reference']?.toString() == refStr) {
          existingEntryDoc = doc;
          oldQty = (data['quantityChanged'] as num?)?.toInt() ?? 0;
          break;
        }
      }

      if (existingEntryDoc != null) {
        // Idempotent Update: Entry for this reference already exists! Update in-place & adjust stock difference!
        final diff = quantityChanged - oldQty;
        final newStock = (existingModel.currentStock + diff) >= 0 ? (existingModel.currentStock + diff) : 0;

        await targetDoc.update({
          'currentStock': newStock,
          if (quantityChanged > 0 && unitPrice > 0) 'purchasePrice': unitPrice,
          if (quantityChanged < 0 && unitPrice > 0) 'sellingPrice': unitPrice,
        }).timeout(const Duration(seconds: 5));

        await existingEntryDoc.reference.update({
          'description': description,
          'timestamp': Timestamp.fromDate(timestamp),
          'quantityChanged': quantityChanged,
          'amount': (unitPrice * quantityChanged.abs()),
        }).timeout(const Duration(seconds: 5));
      } else {
        // New entry for this reference
        final newStock = (existingModel.currentStock + quantityChanged) >= 0
            ? (existingModel.currentStock + quantityChanged)
            : 0;

        await targetDoc.update({
          'currentStock': newStock,
          if (quantityChanged > 0 && unitPrice > 0) 'purchasePrice': unitPrice,
          if (quantityChanged < 0 && unitPrice > 0) 'sellingPrice': unitPrice,
        }).timeout(const Duration(seconds: 5));

        final entry = ProductLedgerEntryModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          description: description,
          timestamp: timestamp,
          reference: refStr,
          quantityChanged: quantityChanged,
          amount: (unitPrice * quantityChanged.abs()),
        );
        await ledgerRef.add(entry.toFirestore()).timeout(const Duration(seconds: 5));
      }
    }
  }

  @override
  Future<void> reverseStockMovement({
    required String productName,
    required int reverseQuantityChange,
    required String reference,
  }) async {
    String cleanName = productName.replaceAll(RegExp(r'\s*\(\+\d+\s*items?\)', caseSensitive: false), '').trim();
    if (cleanName.isEmpty) return;

    final normCleanName = _normalize(cleanName);
    final querySnap = await _products.get().timeout(const Duration(seconds: 5));

    DocumentReference? targetDoc;
    ProductModel? existingModel;

    for (var d in querySnap.docs) {
      final m = ProductModel.fromFirestore(d);
      if (_normalize(m.name) == normCleanName) {
        targetDoc = d.reference;
        existingModel = m;
        break;
      }
    }

    if (targetDoc != null && existingModel != null) {
      // 1. Update stock
      final newStock = (existingModel.currentStock + reverseQuantityChange) >= 0
          ? (existingModel.currentStock + reverseQuantityChange)
          : 0;
      await targetDoc.update({'currentStock': newStock}).timeout(const Duration(seconds: 5));

      // 2. Remove matching ledger entry by reference
      try {
        final ledgerSnap = await targetDoc.collection('ledger').get().timeout(const Duration(seconds: 5));
        for (var doc in ledgerSnap.docs) {
          final data = doc.data();
          final ref = data['reference']?.toString() ?? '';
          if (reference.isNotEmpty && ref == reference) {
            await doc.reference.delete();
          }
        }
      } catch (_) {}
    }
  }
}
