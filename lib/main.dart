import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'data/repositories/firestore_inventory_repository.dart';
import 'data/models/transaction_model.dart';
import 'domain/entities/transaction.dart';
import 'presentation/screens/main_scaffold.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Disable persistence to prevent writes from hanging indefinitely when offline
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: false,
  );

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

Future<void> _fullReSyncStockForAllTransactions() async {
  try {
    final firestore = FirebaseFirestore.instance;

    // 1. Get all products
    final prodSnap = await firestore.collection('products').get().timeout(const Duration(seconds: 5));
    final List<DocumentSnapshot> products = prodSnap.docs;

    // 2. Reset product stocks to 0 and clear existing ledger subcollections
    for (var pDoc in products) {
      await pDoc.reference.update({'currentStock': 0}).timeout(const Duration(seconds: 3));
      try {
        final ledgerSnap = await pDoc.reference.collection('ledger').get();
        for (var lDoc in ledgerSnap.docs) {
          await lDoc.reference.delete();
        }
      } catch (_) {}
    }

    // 3. Get all active transactions
    final txSnap = await firestore.collection('transactions').get().timeout(const Duration(seconds: 5));

    for (var txDoc in txSnap.docs) {
      final tx = TransactionModel.fromFirestore(txDoc);
      final isPurchase = tx.type == TransactionType.purchase;
      final isSale = tx.type == TransactionType.sale;

      if (!isPurchase && !isSale) continue;

      final docNum = tx.docNumber;
      final partyName = tx.partyName.isNotEmpty ? tx.partyName : 'General Party';
      final refStr = docNum.isNotEmpty ? (isPurchase ? 'BILL#$docNum' : 'INV#$docNum') : 'TX#${tx.id}';

      final repo = FirestoreInventoryRepository(firestore: firestore);

      for (var item in tx.displayItems) {
        final qtyChange = isPurchase ? item.quantity : -item.quantity;

        await repo.recordStockMovement(
          productId: '',
          productName: item.productName,
          quantityChanged: qtyChange,
          unitPrice: item.unitPrice,
          reference: refStr,
          description: isPurchase ? 'Purchase from $partyName' : 'Sale to $partyName',
          timestamp: tx.timestamp,
        );
      }
    }
  } catch (e) {
    debugPrint('Error in full stock resync: $e');
  }
}

Future<void> _deduplicateProductLedgers() async {
  try {
    final firestore = FirebaseFirestore.instance;
    final prodSnap = await firestore.collection('products').get().timeout(const Duration(seconds: 5));

    for (var pDoc in prodSnap.docs) {
      final ledgerSnap = await pDoc.reference.collection('ledger').get().timeout(const Duration(seconds: 5));
      final Map<String, List<QueryDocumentSnapshot>> refMap = {};

      for (var lDoc in ledgerSnap.docs) {
        final ref = lDoc.data()['reference']?.toString() ?? 'INIT-ENTRY';
        refMap.putIfAbsent(ref, () => []).add(lDoc);
      }

      int totalStock = 0;

      for (var entryList in refMap.values) {
        // Keep the first document, delete duplicates
        final keepDoc = entryList.first;
        final keepQty = (keepDoc.data() as Map<String, dynamic>)['quantityChanged'] as num? ?? 0;
        totalStock += keepQty.toInt();

        for (int i = 1; i < entryList.length; i++) {
          await entryList[i].reference.delete();
        }
      }

      final cleanStock = totalStock >= 0 ? totalStock : 0;
      await pDoc.reference.update({'currentStock': cleanStock});
    }
  } catch (e) {
    debugPrint('Deduplication error: $e');
  }
}

Future<void> _reSyncStockWithActiveTransactions() async {
  try {
    final firestore = FirebaseFirestore.instance;

    // 1. Fetch active transactions
    final txSnap = await firestore.collection('transactions').get().timeout(const Duration(seconds: 5));
    final activeTxDocs = txSnap.docs;

    // 2. Fetch all products
    final prodSnap = await firestore.collection('products').get().timeout(const Duration(seconds: 5));

    for (var pDoc in prodSnap.docs) {
      final pData = pDoc.data();
      final pName = pData['name']?.toString() ?? '';
      final normName = pName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

      int calculatedStock = 0;

      // Clear existing ledger entries for this product
      try {
        final ledgerSnap = await pDoc.reference.collection('ledger').get();
        for (var lDoc in ledgerSnap.docs) {
          await lDoc.reference.delete();
        }
      } catch (_) {}

      // Re-tally stock only from remaining ACTIVE transactions
      for (var txDoc in activeTxDocs) {
        final txData = txDoc.data();
        final type = txData['type']?.toString();
        final isPurchase = type == 'purchase' || type == 'TransactionType.purchase';
        final isSale = type == 'sale' || type == 'TransactionType.sale';

        if (!isPurchase && !isSale) continue;

        final items = (txData['items'] as List?) ?? [];
        final docNum = txData['docNumber']?.toString() ?? '';
        final partyName = txData['partyName']?.toString() ?? '';
        final timestamp = txData['timestamp'] is Timestamp
            ? (txData['timestamp'] as Timestamp).toDate()
            : DateTime.now();

        if (items.isNotEmpty) {
          for (var itemMap in items) {
            final rawName = (itemMap['productName'] ?? '').toString();
            final normRaw = rawName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

            if (normRaw == normName) {
              final qty = (itemMap['quantity'] as num?)?.toInt() ?? 1;
              final unitPrice = (itemMap['unitPrice'] as num?)?.toDouble() ?? 0.0;
              final qtyChange = isPurchase ? qty : -qty;

              calculatedStock += qtyChange;

              // Record fresh ledger entry
              await pDoc.reference.collection('ledger').add({
                'id': DateTime.now().millisecondsSinceEpoch.toString(),
                'description': isPurchase ? 'Purchase from $partyName' : 'Sale to $partyName',
                'timestamp': timestamp,
                'reference': docNum.isNotEmpty ? (isPurchase ? 'BILL#$docNum' : 'INV#$docNum') : 'DOC-ENTRY',
                'quantityChanged': qtyChange,
                'amount': (unitPrice * qtyChange.abs()),
              });
            }
          }
        } else {
          final rawName = (txData['itemName'] ?? '').toString();
          final normRaw = rawName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

          if (normRaw == normName && rawName.isNotEmpty && rawName != 'Payment Received' && rawName != 'General Item') {
            final qty = (txData['quantity'] as num?)?.toInt() ?? 1;
            final unitPrice = (txData['unitPrice'] as num?)?.toDouble() ?? (txData['amount'] as num?)?.toDouble() ?? 0.0;
            final qtyChange = isPurchase ? qty : -qty;

            calculatedStock += qtyChange;

            await pDoc.reference.collection('ledger').add({
              'id': DateTime.now().millisecondsSinceEpoch.toString(),
              'description': isPurchase ? 'Purchase from $partyName' : 'Sale to $partyName',
              'timestamp': timestamp,
              'reference': docNum.isNotEmpty ? (isPurchase ? 'BILL#$docNum' : 'INV#$docNum') : 'DOC-ENTRY',
              'quantityChanged': qtyChange,
              'amount': (unitPrice * qtyChange.abs()),
            });
          }
        }
      }

      final finalStock = calculatedStock >= 0 ? calculatedStock : 0;
      await pDoc.reference.update({'currentStock': finalStock});
    }
  } catch (e) {
    debugPrint('Error re-syncing stock: $e');
  }
}

Future<void> _fixDuplicateProductsAndSyncStock() async {
  try {
    final firestore = FirebaseFirestore.instance;
    final repo = FirestoreInventoryRepository(firestore: firestore);

    // 1. Delete bad duplicate products ending with (+... items)
    final prodSnap = await firestore.collection('products').get().timeout(const Duration(seconds: 5));
    for (var doc in prodSnap.docs) {
      final name = doc.data()['name']?.toString() ?? '';
      if (name.contains('(+') || name.contains('items)')) {
        try {
          final ledgerSnap = await doc.reference.collection('ledger').get();
          for (var lDoc in ledgerSnap.docs) {
            await lDoc.reference.delete();
          }
        } catch (_) {}
        await doc.reference.delete();
      }
    }

    // 2. Fetch current transactions & record clean stock movements
    final txSnap = await firestore.collection('transactions').get().timeout(const Duration(seconds: 5));

    for (var doc in txSnap.docs) {
      final data = doc.data();
      final type = data['type']?.toString();
      final isPurchase = type == 'purchase' || type == 'TransactionType.purchase';
      final isSale = type == 'sale' || type == 'TransactionType.sale';

      if (!isPurchase && !isSale) continue;

      String rawItemName = data['itemName']?.toString() ?? '';
      rawItemName = rawItemName.replaceAll(RegExp(r'\s*\(\+\d+\s*items?\)', caseSensitive: false), '').trim();

      if (rawItemName.isEmpty || rawItemName == 'Payment Received' || rawItemName == 'General Item') continue;

      final qty = (data['quantity'] as num?)?.toInt() ?? 1;
      final unitPrice = (data['unitPrice'] as num?)?.toDouble() ?? (data['amount'] as num?)?.toDouble() ?? 0.0;
      final docNum = data['docNumber']?.toString() ?? '';
      final partyName = data['partyName']?.toString() ?? '';

      DateTime timestamp = DateTime.now();
      if (data['timestamp'] != null) {
        if (data['timestamp'] is Timestamp) {
          timestamp = (data['timestamp'] as Timestamp).toDate();
        } else {
          timestamp = DateTime.tryParse(data['timestamp'].toString()) ?? DateTime.now();
        }
      }

      final qtyChange = isPurchase ? qty : -qty;

      await repo.recordStockMovement(
        productId: '',
        productName: rawItemName,
        quantityChanged: qtyChange,
        unitPrice: unitPrice,
        reference: docNum.isNotEmpty ? (isPurchase ? 'BILL#$docNum' : 'INV#$docNum') : 'DOC-ENTRY',
        description: isPurchase ? 'Purchase from $partyName' : 'Sale to $partyName',
        timestamp: timestamp,
      );
    }
  } catch (e) {
    debugPrint('Error syncing products: $e');
  }
}

Future<void> _purgeAllExpenses() async {
  try {
    final firestore = FirebaseFirestore.instance;
    final txSnap = await firestore.collection('transactions').get().timeout(const Duration(seconds: 4));
    for (var doc in txSnap.docs) {
      final data = doc.data();
      final type = data['type']?.toString();
      final party = data['partyName']?.toString() ?? '';
      final desc = data['description']?.toString() ?? '';
      if (type == 'expense' || type == 'TransactionType.expense' || desc.startsWith('Expense') || party.contains('Expense')) {
        await doc.reference.delete();
      }
    }
  } catch (_) {}
}

Future<void> _purgeAllDummyData() async {
  try {
    final firestore = FirebaseFirestore.instance;

    // 1. Delete transactions
    final txSnap = await firestore.collection('transactions').get().timeout(const Duration(seconds: 4));
    for (var doc in txSnap.docs) {
      await doc.reference.delete();
    }

    // 2. Delete products & ledgers
    final prodSnap = await firestore.collection('products').get().timeout(const Duration(seconds: 4));
    for (var doc in prodSnap.docs) {
      try {
        final ledgerSnap = await doc.reference.collection('ledger').get();
        for (var lDoc in ledgerSnap.docs) {
          await lDoc.reference.delete();
        }
      } catch (_) {}
      await doc.reference.delete();
    }

    // 3. Delete parties
    final partySnap = await firestore.collection('parties').get().timeout(const Duration(seconds: 4));
    for (var doc in partySnap.docs) {
      await doc.reference.delete();
    }
  } catch (_) {}
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SplitTrade',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF00695C),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00695C),
          primary: const Color(0xFF00695C),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const MainScaffold(),
    );
  }
}
