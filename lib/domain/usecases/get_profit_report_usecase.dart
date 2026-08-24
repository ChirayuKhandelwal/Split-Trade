import '../entities/transaction.dart';
import '../repositories/i_split_trade_repository.dart';

class ProfitReport {
  final double totalRevenue;
  final double totalExpenses;
  final double netProfit;
  final double partnerPayout;
  final List<Transaction> transactions;

  ProfitReport({
    required this.totalRevenue,
    required this.totalExpenses,
    required this.netProfit,
    required this.partnerPayout,
    required this.transactions,
  });
}

class GetProfitReportUseCase {
  final ISplitTradeRepository _repository;

  GetProfitReportUseCase(this._repository);

  Future<ProfitReport> execute() async {
    final transactions = await _repository.getAllTransactions();
    
    double revenue = 0.0;
    double expenses = 0.0;

    for (var tx in transactions) {
      if (tx.type == TransactionType.sale) {
        if (tx.isCreditNote) {
          revenue -= tx.amount;
        } else {
          revenue += tx.amount;
        }
      } else {
        if (tx.isCreditNote) {
          expenses -= tx.amount;
        } else {
          expenses += tx.amount;
        }
      }
    }

    final netProfit = revenue - expenses;
    final partnerPayout = _repository.getPartnerSplit(netProfit);

    return ProfitReport(
      totalRevenue: revenue,
      totalExpenses: expenses,
      netProfit: netProfit,
      partnerPayout: partnerPayout,
      transactions: transactions,
    );
  }
}
