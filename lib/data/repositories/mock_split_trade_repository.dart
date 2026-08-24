import 'dart:async';
import 'package:uuid/uuid.dart';

import '../../domain/entities/transaction.dart';
import '../../domain/repositories/i_split_trade_repository.dart';

class MockSplitTradeRepository implements ISplitTradeRepository {
  final List<Transaction> _transactions = [
    Transaction(
      id: const Uuid().v4(),
      amount: 1500.0,
      type: TransactionType.sale,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      description: 'Diamond Ring Sale',
      partnerId: 'partner1',
    ),
    Transaction(
      id: const Uuid().v4(),
      amount: 500.0,
      type: TransactionType.purchase,
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
      description: 'Gold Chain Purchase',
      partnerId: 'partner1',
    ),
    Transaction(
      id: const Uuid().v4(),
      amount: 100.0,
      type: TransactionType.expense,
      timestamp: DateTime.now().subtract(const Duration(days: 3)),
      description: 'Shop Maintenance',
      partnerId: 'partner2',
    ),
  ];

  @override
  Future<void> addTransaction(Transaction transaction) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));
    _transactions.insert(0, transaction);
  }

  @override
  Future<void> updateTransaction(Transaction transaction) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _transactions.indexWhere((t) => t.id == transaction.id);
    if (index != -1) {
      _transactions[index] = transaction;
    } else {
      _transactions.insert(0, transaction);
    }
  }

  @override
  Future<List<Transaction>> getAllTransactions() async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));
    return List.from(_transactions);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((tx) => tx.id == id);
  }

  @override
  Future<void> recordPayment(String id, double paymentAmount) async {
    final index = _transactions.indexWhere((tx) => tx.id == id);
    if (index != -1) {
      final old = _transactions[index];
      _transactions[index] = Transaction(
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
      );
    }
  }

  @override
  Future<double> calculateNetProfit() async {
    final txs = await getAllTransactions();
    double netProfit = 0.0;
    for (var tx in txs) {
      if (tx.type == TransactionType.sale) {
        netProfit += tx.amount;
      } else {
        netProfit -= tx.amount;
      }
    }
    return netProfit;
  }

  @override
  double getPartnerSplit(double totalProfit) {
    return totalProfit / 2.0;
  }
}
