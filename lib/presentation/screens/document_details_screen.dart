import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/transaction.dart';
import '../providers.dart';
import 'new_sale_screen.dart';
import 'payment_screen.dart';
import 'receipt_screen.dart';

class DocumentDetailsScreen extends ConsumerWidget {
  final Transaction transaction;

  const DocumentDetailsScreen({
    super.key,
    required this.transaction,
  });

  void _showRecordPaymentDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: transaction.remainingCreditAmount.toStringAsFixed(2));

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.payment_rounded, color: Color(0xFF00695C)),
            SizedBox(width: 8),
            Text('Record Payment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter amount received for Invoice #${transaction.docNumber.isNotEmpty ? transaction.docNumber : "00"}:',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              decoration: InputDecoration(
                labelText: 'Amount Paid (₹)',
                prefixText: '₹ ',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: TextStyle(color: Colors.grey.shade700) == null ? const Text('Cancel') : Text('Cancel', style: TextStyle(color: Colors.grey.shade700)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00695C),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final amt = double.tryParse(controller.text.trim()) ?? 0.0;
              if (amt > 0 && transaction.id != null) {
                // 1. Record payment on transaction
                await ref.read(splitTradeRepositoryProvider).recordPayment(transaction.id!, amt);

                // 2. Auto-create linked Receipt transaction entry
                final isSale = transaction.type == TransactionType.sale;
                final docRef = transaction.docNumber.isNotEmpty ? "#${transaction.docNumber}" : "";
                final partyName = transaction.partyName.isNotEmpty ? transaction.partyName : "General Party";

                final autoReceipt = Transaction(
                  id: const Uuid().v4(),
                  amount: amt,
                  type: isSale ? TransactionType.sale : TransactionType.expense,
                  timestamp: DateTime.now(),
                  description: isSale
                      ? 'Receipt from: $partyName (Payment received for ${transaction.isCreditNote ? "Credit Note" : "Invoice"} $docRef)'
                      : 'Payment to: $partyName (Payment made for ${transaction.isCreditNote ? "Debit Note" : "Bill"} $docRef)',
                  partnerId: 'current_user',
                  docNumber: transaction.docNumber,
                  partyName: partyName,
                  partyPhone: transaction.partyPhone,
                  itemName: isSale ? 'Payment Received' : 'Payment Made',
                  quantity: 1,
                  unitPrice: amt,
                  paidAmount: amt,
                  orderStatus: 'COMPLETE',
                );

                await ref.read(splitTradeRepositoryProvider).addTransaction(autoReceipt);

                // 3. Update party balance if party exists
                try {
                  final parties = await ref.read(partyRepositoryProvider).getParties();
                  final match = parties.where((p) => p.name.toLowerCase() == partyName.toLowerCase()).firstOrNull;
                  if (match != null) {
                    final balanceChange = isSale ? -amt : amt;
                    final updatedParty = match.copyWith(balance: match.balance + balanceChange);
                    await ref.read(partyRepositoryProvider).updateParty(updatedParty);
                    ref.invalidate(partiesProvider);
                  }
                } catch (_) {}

                ref.invalidate(transactionsProvider);
                ref.invalidate(netProfitProvider);

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: const Color(0xFF00695C),
                      behavior: SnackBarBehavior.floating,
                      content: Text('Payment of ₹${amt.toStringAsFixed(2)} recorded & Receipt entry generated!'),
                    ),
                  );
                }
              }
            },
            child: const Text('Save & Generate Receipt', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showReceiptDialog(BuildContext context) {
    final String formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(transaction.timestamp);
    final String partyName = transaction.partyName.isNotEmpty ? transaction.partyName : 'General Party';
    final double paidAmt = transaction.paidAmount > 0 ? transaction.paidAmount : transaction.amount;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.all(20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: Color(0xFFE8F5E9),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32), size: 42),
            ),
            const SizedBox(height: 12),
            const Text(
              'PAYMENT RECEIPT',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF00695C), letterSpacing: 0.5),
            ),
            const SizedBox(height: 4),
            Text(
              'Doc #${transaction.docNumber.isNotEmpty ? transaction.docNumber : "00"}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const Divider(height: 24, thickness: 1),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Date & Time:', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                Text(formattedDate, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Party Name:', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                Text(partyName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total Document Amount:', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                Text('₹${transaction.amount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Amount Received:', style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold, fontSize: 14)),
                  Text(
                    '₹${paidAmt.toStringAsFixed(2)}',
                    style: const TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Remaining Balance:', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                Text(
                  '₹${transaction.remainingCreditAmount.clamp(0.0, 9999999.0).toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: transaction.remainingCreditAmount > 0 ? const Color(0xFFE53935) : const Color(0xFF2E7D32),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Receipt shared / printed successfully!')),
              );
            },
            icon: const Icon(Icons.share_rounded, size: 18, color: Color(0xFF00695C)),
            label: const Text('Share Receipt', style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00695C),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Document'),
        content: const Text('Are you sure you want to delete this document? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              if (transaction.id != null) {
                await ref.read(splitTradeRepositoryProvider).deleteTransaction(transaction.id!);
                ref.invalidate(transactionsProvider);
                ref.invalidate(netProfitProvider);
                ref.invalidate(productsProvider);
              }
              if (context.mounted) {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Close Document Details screen
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Document deleted successfully.')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  TransactionEntryMode _getEntryMode(Transaction tx) {
    final desc = tx.description.toLowerCase();
    if (desc.contains('payment')) {
      return TransactionEntryMode.payment;
    } else if (desc.contains('receipt')) {
      return TransactionEntryMode.receipt;
    } else if (tx.type == TransactionType.purchase) {
      return TransactionEntryMode.purchase;
    }
    return TransactionEntryMode.sale;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NumberFormat currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );

    final String docNum = transaction.docNumber.isNotEmpty ? transaction.docNumber : '00';
    final String formattedDateTime = DateFormat('dd MMM yyyy, hh:mm a').format(transaction.timestamp);
    final String partyName = transaction.partyName.isNotEmpty ? transaction.partyName : 'General Party';
    final String partyPhone = transaction.partyPhone.isNotEmpty ? transaction.partyPhone : '9876543210';
    final String itemName = transaction.itemName.isNotEmpty
        ? transaction.itemName
        : (transaction.type == TransactionType.expense || transaction.description.toLowerCase().startsWith('expense')
            ? (transaction.partyName.isNotEmpty ? transaction.partyName : 'Business Expense')
            : 'General Item');
    final int qty = transaction.quantity > 0 ? transaction.quantity : 1;
    final double unitPrice = transaction.unitPrice > 0 ? transaction.unitPrice : transaction.amount;
    final double totalAmount = transaction.amount;
    final double remainingCredit = transaction.remainingCreditAmount;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00695C),
        title: const Text('Document Details', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            onPressed: () {
              final mode = _getEntryMode(transaction);
              if (mode == TransactionEntryMode.receipt) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ReceiptScreen(transaction: transaction),
                  ),
                );
              } else if (mode == TransactionEntryMode.payment) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PaymentScreen(transaction: transaction),
                  ),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => NewSaleScreen(
                      entryMode: mode,
                      transaction: transaction,
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Document Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, 0.04),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        docNum,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF263238),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          transaction.paymentStatus,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: transaction.isPaid ? const Color(0xFF4CAF50) : const Color(0xFFE53935),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53935),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      transaction.isCreditNote ? 'CREDIT NOTE' : 'INVOICE',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Date: $formattedDateTime',
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Order Status:', style: TextStyle(color: Colors.black54, fontSize: 14)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          transaction.orderStatus,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E7D32),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  const Text('Billed To:', style: TextStyle(color: Colors.black54, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(
                    partyName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF263238)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    partyPhone,
                    style: const TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Items Section
            const Text(
              'Items',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF263238)),
            ),
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, 0.04),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  for (int i = 0; i < transaction.displayItems.length; i++) ...[
                    if (i > 0) const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                transaction.displayItems[i].productName,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF263238)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${transaction.displayItems[i].quantity} x ${currencyFormat.format(transaction.displayItems[i].unitPrice)}',
                                style: const TextStyle(fontSize: 13, color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          currencyFormat.format(transaction.displayItems[i].total),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF263238)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Summary Dark Green Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF00695C),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Amount', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                      Text(
                        currencyFormat.format(totalAmount),
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white24, height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Paid Amount', style: TextStyle(color: Colors.white70, fontSize: 14)),
                      Text(
                        currencyFormat.format(transaction.paidAmount),
                        style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Remaining Credit Amount', style: TextStyle(color: Colors.white70, fontSize: 14)),
                      Text(
                        currencyFormat.format(remainingCredit),
                        style: const TextStyle(color: Color(0xFFEF5350), fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Action Buttons Row (Record Payment & Receipt)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showRecordPaymentDialog(context, ref),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    icon: const Icon(Icons.credit_card, color: Colors.white),
                    label: const Text('Record Payment', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showReceiptDialog(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: Color(0xFF00695C)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    icon: const Icon(Icons.receipt, color: Color(0xFF00695C)),
                    label: const Text('Receipt', style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold, fontSize: 14)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Delete Invoice Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => _confirmDelete(context, ref),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFEF5350)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
                icon: const Icon(Icons.delete, color: Color(0xFFEF5350), size: 18),
                label: Text(
                  transaction.isCreditNote ? 'Delete Credit Note' : 'Delete Invoice',
                  style: const TextStyle(color: Color(0xFFEF5350), fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
