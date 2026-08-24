import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/transaction.dart';
import '../providers.dart';
import '../widgets/transaction_card.dart';
import 'new_sale_screen.dart';
import 'payment_screen.dart';
import 'receipt_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionsProvider);
    final netProfitAsync = ref.watch(netProfitProvider);
    final partnerSplitAsync = ref.watch(partnerSplitProvider);
    final productsAsync = ref.watch(productsProvider);
    final partiesAsync = ref.watch(partiesProvider);

    final currencyFormatter = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      body: CustomScrollView(
        slivers: [
          // Header Banner
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.only(left: 16, right: 16, top: 44, bottom: 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF004D40), Color(0xFF00695C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'SplitTrade Enterprise',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                        SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '👋 Welcome back, Business Partner',
                            style: TextStyle(fontSize: 11, color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.greenAccent.withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.circle, color: Colors.greenAccent, size: 8),
                        SizedBox(width: 4),
                        Text('Active Store', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Profit & Partner Split Cards Row
                  Row(
                    children: [
                      // Total Net Profit Card
                      Expanded(
                        child: _buildHeroCard(
                          title: 'TOTAL NET PROFIT',
                          asyncValue: netProfitAsync,
                          formatter: currencyFormatter,
                          icon: Icons.trending_up_rounded,
                          gradientColors: [const Color(0xFF004D40), const Color(0xFF00796B)],
                          subtitle: 'Sales - Expenses',
                          onTap: () {
                            ref.read(reportsTabProvider.notifier).setTab(5); // Expenses tab
                            ref.read(mainTabProvider.notifier).setTab(3); // Reports screen
                          },
                        ),
                      ),
                      const SizedBox(width: 12),

                      // 50% Partner Split Card
                      Expanded(
                        child: _buildHeroCard(
                          title: 'YOUR 50% SHARE',
                          asyncValue: partnerSplitAsync,
                          formatter: currencyFormatter,
                          icon: Icons.handshake_rounded,
                          gradientColors: [const Color(0xFF1A237E), const Color(0xFF303E9F)],
                          subtitle: 'Equal Partner Split',
                          onTap: () {
                            ref.read(reportsTabProvider.notifier).setTab(5); // Expenses tab
                            ref.read(mainTabProvider.notifier).setTab(3); // Reports screen
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // KPI Summary Cards Grid
                  transactionsAsync.maybeWhen(
                    data: (txList) {
                      double totalSales = 0;
                      double totalExpenses = 0;
                      for (var tx in txList) {
                        if (tx.type == TransactionType.sale && !tx.isCreditNote) {
                          totalSales += tx.amount;
                        } else if (tx.type == TransactionType.expense) {
                          totalExpenses += tx.amount;
                        }
                      }

                      final lowStockCount = productsAsync.maybeWhen(
                        data: (prods) => prods.where((p) => p.currentStock <= p.minStockAlert).length,
                        orElse: () => 0,
                      );

                      final partiesCount = partiesAsync.maybeWhen(
                        data: (parties) => parties.length,
                        orElse: () => 0,
                      );

                      return GridView.count(
                        crossAxisCount: 4,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 0.9,
                        children: [
                          _buildKpiMiniCard(
                            'Sales Today',
                            currencyFormatter.format(totalSales),
                            Icons.point_of_sale_rounded,
                            const Color(0xFF2E7D32),
                            const Color(0xFFE8F5E9),
                            onTap: () {
                              ref.read(ledgerTabProvider.notifier).setTab(0); // Sales tab
                              ref.read(mainTabProvider.notifier).setTab(1); // Ledger screen
                            },
                          ),
                          _buildKpiMiniCard(
                            'Low Stock',
                            '$lowStockCount Items',
                            Icons.warning_amber_rounded,
                            const Color(0xFFE65100),
                            const Color(0xFFFFF3E0),
                            onTap: () {
                              ref.read(lowStockFilterProvider.notifier).setLowStock(true);
                              ref.read(mainTabProvider.notifier).setTab(2); // Inventory screen
                            },
                          ),
                          _buildKpiMiniCard(
                            'Parties',
                            '$partiesCount Total',
                            Icons.people_alt_rounded,
                            const Color(0xFF1565C0),
                            const Color(0xFFE3F2FD),
                            onTap: () {
                              ref.read(reportsTabProvider.notifier).setTab(1); // Parties tab
                              ref.read(mainTabProvider.notifier).setTab(3); // Reports screen
                            },
                          ),
                          _buildKpiMiniCard(
                            'Expenses',
                            currencyFormatter.format(totalExpenses),
                            Icons.receipt_long_rounded,
                            const Color(0xFFC62828),
                            const Color(0xFFFFEBEE),
                            onTap: () {
                              ref.read(reportsTabProvider.notifier).setTab(5); // Expenses tab
                              ref.read(mainTabProvider.notifier).setTab(3); // Reports screen
                            },
                          ),
                        ],
                      );
                    },
                    orElse: () => const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 16),

                  // Today's Collection Tracker Card
                  transactionsAsync.maybeWhen(
                    data: (txList) => _buildTodayCollectionTracker(
                      txList,
                      currencyFormatter,
                      onTap: () {
                        ref.read(reportsTabProvider.notifier).setTab(2); // Cashbook tab
                        ref.read(mainTabProvider.notifier).setTab(3); // Reports screen
                      },
                    ),
                    orElse: () => const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 16),

                  // Weekly Sales Analytics Chart Card
                  transactionsAsync.maybeWhen(
                    data: (txList) => _buildWeeklySalesAnalyticsChart(
                      txList,
                      currencyFormatter,
                      onTap: () {
                        ref.read(reportsTabProvider.notifier).setTab(0); // Overview tab
                        ref.read(mainTabProvider.notifier).setTab(3); // Reports screen
                      },
                    ),
                    orElse: () => const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 16),

                  // Quick Action Buttons Row
                  Row(
                    children: [
                      _buildShortcutButton(
                        context,
                        label: 'New Sale',
                        icon: Icons.add_shopping_cart_rounded,
                        color: const Color(0xFF2E7D32),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const NewSaleScreen(entryMode: TransactionEntryMode.sale),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildShortcutButton(
                        context,
                        label: 'New Purchase',
                        icon: Icons.add_business_rounded,
                        color: const Color(0xFFC62828),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const NewSaleScreen(entryMode: TransactionEntryMode.purchase),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildShortcutButton(
                        context,
                        label: 'Record Payment',
                        icon: Icons.payment_rounded,
                        color: const Color(0xFF1565C0),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const PaymentScreen(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildShortcutButton(
                        context,
                        label: 'Receive Payment',
                        icon: Icons.price_check_rounded,
                        color: const Color(0xFFE65100),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ReceiptScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Recent Transactions Section Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Transactions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      ref.read(mainTabProvider.notifier).setTab(1); // Switch to Ledger
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: const Text(
                        'View Ledger ›',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF00695C),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Recent Transactions List
          transactionsAsync.when(
            data: (transactions) {
              if (transactions.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Text('No transactions recorded yet.', style: TextStyle(color: Colors.grey)),
                    ),
                  ),
                );
              }

              final recentList = transactions.take(5).toList();
              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final tx = recentList[index];
                      return TransactionCard(transaction: tx);
                    },
                    childCount: recentList.length,
                  ),
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(
              child: Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
            ),
            error: (err, stack) => SliverToBoxAdapter(
              child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Error loading transactions: $err'))),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
    );
  }

  Widget _buildHeroCard({
    required String title,
    required AsyncValue<double> asyncValue,
    required NumberFormat formatter,
    required IconData icon,
    required List<Color> gradientColors,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                ),
                Icon(icon, color: Colors.white70, size: 18),
              ],
            ),
            const SizedBox(height: 8),
            asyncValue.when(
              data: (value) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatter.format(value),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
              loading: () => const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
              error: (err, stack) => const Text('Error', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 10)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiMiniCard(String label, String value, IconData icon, Color color, Color bg, {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 14),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: color),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(fontSize: 9, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayCollectionTracker(List<Transaction> txList, NumberFormat formatter, {required VoidCallback onTap}) {
    final now = DateTime.now();
    double todayCash = 0;
    double todayDigital = 0;

    for (var tx in txList) {
      if (tx.timestamp.year == now.year && tx.timestamp.month == now.month && tx.timestamp.day == now.day) {
        if (tx.paidAmount > 0) {
          final desc = tx.description.toLowerCase();
          if (desc.contains('upi') || desc.contains('card') || desc.contains('bank')) {
            todayDigital += tx.paidAmount;
          } else {
            todayCash += tx.paidAmount;
          }
        }
      }
    }

    final totalTodayCollected = todayCash + todayDigital;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFE0F2F1),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF80CBC4)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(color: Color(0xFF00695C), shape: BoxShape.circle),
              child: const Icon(Icons.payments_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(
                        child: Text(
                          'TODAY\'S COLLECTION',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF004D40), letterSpacing: 0.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(formatter.format(totalTodayCollected), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF004D40))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text('💵 Cash: ${formatter.format(todayCash)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF00695C))),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text('📱 UPI/Card: ${formatter.format(todayDigital)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF00695C))),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklySalesAnalyticsChart(List<Transaction> txList, NumberFormat formatter, {required VoidCallback onTap}) {
    final now = DateTime.now();
    final List<double> dailySales = List.filled(7, 0.0);
    final List<String> dayLabels = [];

    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      dayLabels.add(DateFormat('E').format(date)); // e.g. Mon, Tue

      for (var tx in txList) {
        if (tx.type == TransactionType.sale && !tx.isCreditNote) {
          if (tx.timestamp.year == date.year && tx.timestamp.month == date.month && tx.timestamp.day == date.day) {
            dailySales[6 - i] += tx.amount;
          }
        }
      }
    }

    double maxSale = dailySales.reduce((a, b) => a > b ? a : b);
    if (maxSale == 0) maxSale = 1.0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Row(
                  children: [
                    Icon(Icons.bar_chart_rounded, color: Color(0xFF00695C), size: 20),
                    SizedBox(width: 8),
                    Text('7-Day Sales Trend', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B))),
                  ],
                ),
                Text('Weekly Analytics', style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),

            // Bar Chart Visualization
            SizedBox(
              height: 90,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (index) {
                  final sale = dailySales[index];
                  final ratio = (sale / maxSale).clamp(0.08, 1.0);
                  final isToday = index == 6;

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (sale > 0)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '₹${sale.toInt()}',
                            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                          ),
                        ),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 20,
                        height: 55 * ratio,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isToday
                                ? [const Color(0xFF004D40), const Color(0xFF00796B)]
                                : [const Color(0xFF80CBC4), const Color(0xFFB2DFDB)],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        dayLabels[index],
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                          color: isToday ? const Color(0xFF00695C) : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShortcutButton(BuildContext context, {required String label, required IconData icon, required Color color, required VoidCallback onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.2)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
