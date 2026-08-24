import '../entities/transaction.dart';

abstract class ISplitTradeRepository {
  Future<void> addTransaction(Transaction transaction);
  Future<void> updateTransaction(Transaction transaction);
  Future<List<Transaction>> getAllTransactions();
  Future<void> deleteTransaction(String id);
  Future<void> recordPayment(String id, double paymentAmount);
  
  /// Calculates (Total Revenue - Total Expenses)
  Future<double> calculateNetProfit();
  
  /// Returns the 50/50 split for two partners
  double getPartnerSplit(double totalProfit);
}
