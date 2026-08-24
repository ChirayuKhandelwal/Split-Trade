import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/party.dart';
import '../../domain/entities/transaction.dart';
import '../providers.dart';
import 'add_party_screen.dart';
import 'document_details_screen.dart';
import 'new_sale_screen.dart';
import 'payment_screen.dart';
import 'receipt_screen.dart';

class PartyDetailsScreen extends ConsumerWidget {
  final Party party;

  const PartyDetailsScreen({
    super.key,
    required this.party,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch partiesProvider to get updated party instance
    final partiesAsync = ref.watch(partiesProvider);
    final currentParty = partiesAsync.maybeWhen(
      data: (parties) {
        final matches = parties.where((p) => p.id == party.id || p.name.trim().toLowerCase() == party.name.trim().toLowerCase());
        return matches.isNotEmpty ? matches.first : party;
      },
      orElse: () => party,
    );

    final transactionsAsync = ref.watch(transactionsProvider);
    final currencyFormatter = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00695C),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          currentParty.name,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: Colors.white),
            tooltip: 'Edit Party Details',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddPartyScreen(party: currentParty),
                ),
              );
            },
          ),
        ],
      ),
      body: transactionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF00695C))),
        error: (err, stack) => Center(child: Text('Error loading party transactions: $err')),
        data: (transactions) {
          // 1. Filter party transactions by name or phone
          final partyNameLower = currentParty.name.toLowerCase().trim();
          final partyPhoneClean = currentParty.phone.trim();

          final partyTxList = transactions.where((tx) {
            final txPartyLower = tx.partyName.toLowerCase().trim();
            final txPhoneClean = tx.partyPhone.trim();
            return txPartyLower == partyNameLower ||
                (partyPhoneClean.isNotEmpty && txPhoneClean == partyPhoneClean) ||
                tx.partnerId == currentParty.id;
          }).toList();

          // Sort by timestamp descending
          partyTxList.sort((a, b) => b.timestamp.compareTo(a.timestamp));

          // 2. Compute dynamic live balance
          double dynamicBalance = currentParty.balance; // start with explicit opening balance if set
          for (final tx in partyTxList) {
            final isReceipt = tx.description.toLowerCase().contains('receipt from') || tx.itemName == 'Payment Received';
            final isPayment = tx.description.toLowerCase().contains('payment to') || tx.itemName == 'Payment Made';

            if (isReceipt) {
              dynamicBalance -= tx.amount;
            } else if (isPayment) {
              dynamicBalance += tx.amount;
            } else if (tx.type == TransactionType.purchase) {
              if (tx.isCreditNote) {
                dynamicBalance += tx.remainingCreditAmount;
              } else {
                dynamicBalance -= tx.remainingCreditAmount; // Purchase credit -> You Will Pay (-)
              }
            } else if (tx.type == TransactionType.sale) {
              if (tx.isCreditNote) {
                dynamicBalance -= tx.remainingCreditAmount;
              } else {
                dynamicBalance += tx.remainingCreditAmount; // Sale credit -> You Will Receive (+)
              }
            }
          }

          final bool isYouPay = dynamicBalance < 0;
          final bool isYouReceive = dynamicBalance > 0;
          final String formattedNetBalance = currencyFormatter.format(dynamicBalance.abs());

          return Column(
            children: [
              // Hero Gradient Header Banner Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF004D40), Color(0xFF00695C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Text(
                      formattedNetBalance,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Dynamic Status Pill Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: isYouPay
                            ? const Color(0xFFFFEBEE)
                            : (isYouReceive ? const Color(0xFFE8F5E9) : Colors.white.withOpacity(0.2)),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isYouPay
                            ? '🔴 You Will Pay (Paise Dene Hai)'
                            : (isYouReceive ? '🟢 You Will Receive (Paise Lene Hai)' : '⚪ All Settled (₹0.00)'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isYouPay
                              ? const Color(0xFFC62828)
                              : (isYouReceive ? const Color(0xFF2E7D32) : Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Phone & Quick Contact Buttons
                    if (currentParty.phone.isNotEmpty)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.phone_rounded, color: Colors.white70, size: 14),
                                const SizedBox(width: 6),
                                Text(
                                  currentParty.phone,
                                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              // Quick Actions Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const NewSaleScreen(entryMode: TransactionEntryMode.sale),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_shopping_cart_rounded, size: 16, color: Colors.white),
                        label: const Text('+ Sale Invoice', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFC62828),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const NewSaleScreen(entryMode: TransactionEntryMode.purchase),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_business_rounded, size: 16, color: Colors.white),
                        label: const Text('+ Purchase Bill', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),

              // Transactions Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Transaction History',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2F1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${partyTxList.length} Records',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                      ),
                    ),
                  ],
                ),
              ),

              // Transactions List View
              Expanded(
                child: partyTxList.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.receipt_long_outlined, size: 54, color: Colors.grey.shade300),
                            const SizedBox(height: 12),
                            Text(
                              'No transactions recorded for ${currentParty.name}.',
                              style: TextStyle(fontSize: 14, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        itemCount: partyTxList.length,
                        itemBuilder: (context, index) {
                          final tx = partyTxList[index];
                          final isPurchase = tx.type == TransactionType.purchase;
                          final isSale = tx.type == TransactionType.sale;
                          final formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(tx.timestamp);
                          final docNumStr = tx.docNumber.isNotEmpty ? tx.docNumber : '00';
                          final docPrefix = tx.isCreditNote ? (isSale ? 'CN' : 'DN') : (isSale ? 'INV' : 'BILL');

                          Color cardBg = isSale ? const Color(0xFFE3F2FD) : const Color(0xFFFFF3E0);
                          Color iconColor = isSale ? const Color(0xFF1976D2) : const Color(0xFFE65100);
                          IconData iconData = isSale ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;
                          Color amountColor = isSale ? const Color(0xFF1976D2) : const Color(0xFFE65100);

                          if (tx.itemName == 'Payment Received' || tx.itemName == 'Payment Made') {
                            cardBg = const Color(0xFFE8F5E9);
                            iconColor = const Color(0xFF2E7D32);
                            iconData = Icons.payment_rounded;
                            amountColor = const Color(0xFF2E7D32);
                          }

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2)),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => DocumentDetailsScreen(transaction: tx),
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(color: cardBg, shape: BoxShape.circle),
                                        child: Icon(iconData, color: iconColor, size: 20),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    tx.description.isNotEmpty ? tx.description : (isSale ? 'Sale Invoice' : 'Purchase Invoice'),
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Text(
                                                  formattedDate,
                                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFFE0F2F1),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    '$docPrefix#$docNumStr',
                                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '${isSale ? "+" : "-"}${currencyFormatter.format(tx.amount)}',
                                            style: TextStyle(color: amountColor, fontWeight: FontWeight.bold, fontSize: 14),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: tx.isPaid
                                                      ? const Color(0xFFE8F5E9)
                                                      : (tx.isPartial ? const Color(0xFFFFF3E0) : const Color(0xFFFFEBEE)),
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  tx.paymentStatus,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: tx.isPaid
                                                        ? const Color(0xFF2E7D32)
                                                        : (tx.isPartial ? const Color(0xFFE65100) : const Color(0xFFC62828)),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF00695C)),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
