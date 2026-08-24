import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/i_split_trade_repository.dart';
import '../models/transaction_model.dart';
import 'firestore_inventory_repository.dart';

class SplitTradeRepository implements ISplitTradeRepository {
  final FirebaseFirestore _firestore;

  final List<Transaction> _inMemoryTransactions = [];

  SplitTradeRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _transactions => _firestore.collection('transactions');

  @override
  Future<void> addTransaction(Transaction transaction) async {
    _inMemoryTransactions.insert(0, transaction);
    try {
      final model = TransactionModel(
        id: transaction.id,
        amount: transaction.amount,
        type: transaction.type,
        timestamp: transaction.timestamp,
        description: transaction.description,
        partnerId: transaction.partnerId,
        docNumber: transaction.docNumber,
        isCreditNote: transaction.isCreditNote,
        partyName: transaction.partyName,
        partyPhone: transaction.partyPhone,
        itemName: transaction.itemName,
        quantity: transaction.quantity,
        unitPrice: transaction.unitPrice,
        paidAmount: transaction.paidAmount,
        orderStatus: transaction.orderStatus,
        items: transaction.items,
      );
      if (transaction.id != null) {
        await _transactions.doc(transaction.id).set(model.toFirestore()).timeout(const Duration(seconds: 4));
      } else {
        await _transactions.add(model.toFirestore()).timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
  }

  @override
  Future<void> updateTransaction(Transaction transaction) async {
    final index = _inMemoryTransactions.indexWhere((t) => t.id == transaction.id);
    if (index != -1) {
      _inMemoryTransactions[index] = transaction;
    } else {
      _inMemoryTransactions.insert(0, transaction);
    }

    try {
      if (transaction.id != null) {
        final model = TransactionModel(
          id: transaction.id,
          amount: transaction.amount,
          type: transaction.type,
          timestamp: transaction.timestamp,
          description: transaction.description,
          partnerId: transaction.partnerId,
          docNumber: transaction.docNumber,
          isCreditNote: transaction.isCreditNote,
          partyName: transaction.partyName,
          partyPhone: transaction.partyPhone,
          itemName: transaction.itemName,
          quantity: transaction.quantity,
          unitPrice: transaction.unitPrice,
          paidAmount: transaction.paidAmount,
          orderStatus: transaction.orderStatus,
          items: transaction.items,
        );
        await _transactions.doc(transaction.id!).set(model.toFirestore(), SetOptions(merge: true)).timeout(const Duration(seconds: 4));
      }
    } catch (_) {}
  }

  @override
  Future<List<Transaction>> getAllTransactions() async {
    try {
      final snapshot = await _transactions
          .orderBy('timestamp', descending: true)
          .get()
          .timeout(const Duration(seconds: 4));
      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.map((doc) => TransactionModel.fromFirestore(doc)).toList();
      }
    } catch (_) {}
    return List.from(_inMemoryTransactions);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    Transaction? targetTx;
    final index = _inMemoryTransactions.indexWhere((tx) => tx.id == id);
    if (index != -1) {
      targetTx = _inMemoryTransactions[index];
    } else {
      try {
        final docSnap = await _transactions.doc(id).get().timeout(const Duration(seconds: 4));
        if (docSnap.exists) {
          targetTx = TransactionModel.fromFirestore(docSnap);
        }
      } catch (_) {}
    }

    if (targetTx != null) {
      final isPurchase = targetTx.type == TransactionType.purchase;
      final isSale = targetTx.type == TransactionType.sale;

      if (isPurchase || isSale) {
        final invRepo = FirestoreInventoryRepository();
        final docNum = targetTx.docNumber;
        final refStr = docNum.isNotEmpty ? (isPurchase ? 'BILL#$docNum' : 'INV#$docNum') : 'TX#${targetTx.id}';

        for (var item in targetTx.displayItems) {
          final reverseQty = isPurchase ? -item.quantity : item.quantity;
          await invRepo.reverseStockMovement(
            productName: item.productName,
            reverseQuantityChange: reverseQty,
            reference: refStr,
          );
        }
      }
    }

    _inMemoryTransactions.removeWhere((tx) => tx.id == id);
    try {
      await _transactions.doc(id).delete().timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  @override
  Future<void> recordPayment(String id, double paymentAmount) async {
    final index = _inMemoryTransactions.indexWhere((tx) => tx.id == id);
    if (index != -1) {
      final old = _inMemoryTransactions[index];
      final updated = Transaction(
        id: old.id,
        amount: old.amount,
        type: old.type,
        timestamp: old.timestamp,
        description: old.description,
        partnerId: old.partnerId,
        docNumber: old.docNumber,
        isCreditNote: old.isCreditNote,
        partyName: old.partyName,
        partyPhone: old.partyPhone,
        itemName: old.itemName,
        quantity: old.quantity,
        unitPrice: old.unitPrice,
        paidAmount: old.paidAmount + paymentAmount,
        orderStatus: old.orderStatus,
        items: old.items,
      );
      _inMemoryTransactions[index] = updated;

      try {
        final model = TransactionModel(
          id: updated.id,
          amount: updated.amount,
          type: updated.type,
          timestamp: updated.timestamp,
          description: updated.description,
          partnerId: updated.partnerId,
          docNumber: updated.docNumber,
          isCreditNote: updated.isCreditNote,
          partyName: updated.partyName,
          partyPhone: updated.partyPhone,
          itemName: updated.itemName,
          quantity: updated.quantity,
          unitPrice: updated.unitPrice,
          paidAmount: updated.paidAmount,
          orderStatus: updated.orderStatus,
          items: updated.items,
        );
        await _transactions.doc(id).update(model.toFirestore()).timeout(const Duration(seconds: 4));
      } catch (_) {}
    }
  }

  @override
  Future<double> calculateNetProfit() async {
    final transactions = await getAllTransactions();
    double netProfit = 0.0;

    for (var tx in transactions) {
      if (tx.type == TransactionType.sale) {
        if (tx.isCreditNote) {
          netProfit -= tx.amount;
        } else {
          netProfit += tx.amount;
        }
      } else if (tx.type == TransactionType.purchase || tx.type == TransactionType.expense) {
        if (tx.isCreditNote) {
          netProfit += tx.amount;
        } else {
          netProfit -= tx.amount;
        }
      }
    }

    return netProfit;
  }

  @override
  double getPartnerSplit(double totalProfit) {
    return totalProfit / 2.0;
  }

  Future<void> purgeAllDummyData() async {
    _inMemoryTransactions.clear();
    try {
      final txSnapshot = await _transactions.get().timeout(const Duration(seconds: 4));
      for (var doc in txSnapshot.docs) {
        await doc.reference.delete();
      }
    } catch (_) {}

    try {
      final prodSnapshot = await _firestore.collection('products').get().timeout(const Duration(seconds: 4));
      for (var doc in prodSnapshot.docs) {
        final ledgerSnap = await doc.reference.collection('ledger').get();
        for (var lDoc in ledgerSnap.docs) {
          await lDoc.reference.delete();
        }
        await doc.reference.delete();
      }
    } catch (_) {}

    try {
      final partySnapshot = await _firestore.collection('parties').get().timeout(const Duration(seconds: 4));
      for (var doc in partySnapshot.docs) {
        await doc.reference.delete();
      }
    } catch (_) {}
  }
}
