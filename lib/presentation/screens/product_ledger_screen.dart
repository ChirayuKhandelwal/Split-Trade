import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/product.dart';
import '../../domain/entities/transaction.dart';
import '../providers.dart';
import 'add_product_screen.dart';
import 'document_details_screen.dart';

class ProductLedgerScreen extends ConsumerWidget {
  final Product product;

  const ProductLedgerScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsProvider);
    final currentProduct = productsAsync.maybeWhen(
      data: (products) {
        final matches = products.where((p) => p.id == product.id || p.name.trim().toLowerCase() == product.name.trim().toLowerCase());
        return matches.isNotEmpty ? matches.first : product;
      },
      orElse: () => product,
    );

    final ledgerAsync = ref.watch(productLedgerProvider(currentProduct.id.isNotEmpty ? currentProduct.id : currentProduct.name));
    final currencyFormatter = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00695C),
        elevation: 0,
        title: const Text('Product Stock Ledger', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: Colors.white),
            tooltip: 'Edit Product Details',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddProductScreen(product: currentProduct),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Hero Gradient Header Card
          Container(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentProduct.name,
                            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Brand: ${currentProduct.brand.isNotEmpty ? currentProduct.brand : "General"} • Category: ${currentProduct.category.isNotEmpty ? currentProduct.category : "General"}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.inventory_2_rounded, color: Colors.white, size: 28),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Stock & Price Counters Row
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('CURRENT STOCK', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                            const SizedBox(height: 4),
                            Text(
                              '${currentProduct.currentStock} Units',
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('SELLING PRICE', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                            const SizedBox(height: 4),
                            Text(
                              currencyFormatter.format(currentProduct.sellingPrice),
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Ledger Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  'Stock Movement History',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                ),
                Text('Tap item to view Bill Details', style: TextStyle(fontSize: 11, color: Color(0xFF00695C), fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // History Entries Timeline List
          Expanded(
            child: ledgerAsync.when(
              data: (entries) {
                if (entries.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history_toggle_off_rounded, size: 56, color: Colors.grey.shade300),
                          const SizedBox(height: 12),
                          Text(
                            'No stock movements recorded for ${currentProduct.name}.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    final isPositive = entry.quantityChanged > 0;
                    final qtyText = '${isPositive ? "+" : ""}${entry.quantityChanged} Units';
                    final qtyColor = isPositive ? const Color(0xFF2E7D32) : const Color(0xFFC62828);
                    final bg = isPositive ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE);

                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          final txsAsync = ref.read(transactionsProvider);
                          final txList = txsAsync.asData?.value ?? [];

                          final rawRef = entry.reference;
                          final docNum = rawRef.replaceAll(RegExp(r'^(BILL#|INV#|TX#)', caseSensitive: false), '').trim();

                          Transaction? match;
                          for (var tx in txList) {
                            if ((docNum.isNotEmpty && tx.docNumber == docNum) || tx.id == docNum || rawRef == 'TX#${tx.id}') {
                              match = tx;
                              break;
                            }
                          }

                          if (match == null && docNum.isNotEmpty) {
                            for (var tx in txList) {
                              if (tx.partyName.toLowerCase().contains(entry.description.toLowerCase()) ||
                                  entry.description.toLowerCase().contains(tx.partyName.toLowerCase())) {
                                match = tx;
                                break;
                              }
                            }
                          }

                          if (match != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DocumentDetailsScreen(transaction: match!),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: const Color(0xFF00695C),
                                behavior: SnackBarBehavior.floating,
                                content: Text('Document Details for ${entry.reference.isNotEmpty ? entry.reference : "Entry"}'),
                              ),
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2)),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                                child: Icon(
                                  isPositive ? Icons.add_shopping_cart_rounded : Icons.shopping_cart_checkout_rounded,
                                  color: qtyColor,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.description,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Text(
                                          DateFormat('dd MMM yyyy, hh:mm a').format(entry.timestamp),
                                          style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                                        ),
                                        if (entry.reference.isNotEmpty) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE0F2F1),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              entry.reference,
                                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    qtyText,
                                    style: TextStyle(color: qtyColor, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Text(
                                        currencyFormatter.format(entry.amount),
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.w600),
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
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF00695C))),
              error: (err, stack) => Center(child: Text('Error loading history: $err')),
            ),
          ),
        ],
      ),
    );
  }
}
