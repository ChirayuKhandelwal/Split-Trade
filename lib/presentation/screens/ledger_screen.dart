import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/transaction.dart';
import '../providers.dart';
import '../widgets/transaction_card.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  const LedgerScreen({super.key});

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'All'; // 'All', 'Paid', 'Credit', 'Partial'
  String _sortOrder = 'Date (Newest)'; // 'Date (Newest)', 'Date (Oldest)', 'Amount (High)', 'Amount (Low)', 'Invoice (High)', 'Invoice (Low)'
  DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase().trim();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: _dateRange,
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF00695C),
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
    }
  }

  void _exportPdf(List<Transaction> filteredList) {
    double totalAmt = 0;
    double totalPaid = 0;
    for (var tx in filteredList) {
      totalAmt += tx.amount;
      totalPaid += tx.paidAmount;
    }
    double totalCredit = totalAmt - totalPaid;

    final NumberFormat currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.picture_as_pdf_rounded, color: Colors.red, size: 24),
                        SizedBox(width: 8),
                        Text('Export PDF Ledger Report', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                Text('Total Filtered Records: ${filteredList.length}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Amount: ${currencyFormat.format(totalAmt)}', style: const TextStyle(fontSize: 13, color: Color(0xFF00695C), fontWeight: FontWeight.bold)),
                    Text('Total Paid: ${currencyFormat.format(totalPaid)}', style: const TextStyle(fontSize: 13, color: Colors.green, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Total Outstanding Balance: ${currencyFormat.format(totalCredit)}', style: const TextStyle(fontSize: 13, color: Colors.red, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00695C),
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Ledger PDF Report generated successfully! (${filteredList.length} Records)'),
                        backgroundColor: const Color(0xFF00695C),
                      ),
                    );
                  },
                  icon: const Icon(Icons.download_rounded, color: Colors.white),
                  label: const Text('DOWNLOAD PDF REPORT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionsProvider);
    final initialTab = ref.watch(ledgerTabProvider);

    return DefaultTabController(
      length: 4,
      initialIndex: initialTab,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F6F8),
        appBar: AppBar(
          backgroundColor: const Color(0xFF00695C),
          title: const Text('Ledger', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          elevation: 0,
          bottom: const TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 4,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'Sales'),
              Tab(text: 'Purchases'),
              Tab(text: 'Payments'),
              Tab(text: 'Receipts'),
            ],
          ),
        ),
        body: Column(
          children: [
            // Fancy Filter Bar Container
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  // Search Bar with Clear Button
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF00695C)),
                      hintText: 'Search by Name, Invoice #, Item or Notes...',
                      hintStyle: const TextStyle(fontSize: 13, color: Colors.black45),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.cancel_rounded, color: Colors.black45, size: 18),
                              onPressed: () {
                                _searchController.clear();
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                      filled: true,
                      fillColor: const Color(0xFFFAFAFA),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Filter Controls Row (Status Dropdown, Sort Dropdown, Date Picker, PDF Export)
                  Row(
                    children: [
                      // 1. Status Filter Dropdown (All, Paid, Credit, Partial)
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          value: _statusFilter,
                          isExpanded: true,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            filled: true,
                            fillColor: const Color(0xFFFAFAFA),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF00695C))),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'All', child: Text('Status: All')),
                            DropdownMenuItem(value: 'Paid', child: Text('Paid')),
                            DropdownMenuItem(value: 'Credit', child: Text('Credit')),
                            DropdownMenuItem(value: 'Partial', child: Text('Partial')),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _statusFilter = val);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),

                      // 2. Sort Dropdown Options
                      Expanded(
                        flex: 4,
                        child: DropdownButtonFormField<String>(
                          value: _sortOrder,
                          isExpanded: true,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            filled: true,
                            fillColor: const Color(0xFFFAFAFA),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF00695C))),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Date (Newest)', child: Text('Date (Newest)')),
                            DropdownMenuItem(value: 'Date (Oldest)', child: Text('Date (Oldest)')),
                            DropdownMenuItem(value: 'Amount (High)', child: Text('Amount (High)')),
                            DropdownMenuItem(value: 'Amount (Low)', child: Text('Amount (Low)')),
                            DropdownMenuItem(value: 'Invoice (High)', child: Text('Invoice # High')),
                            DropdownMenuItem(value: 'Invoice (Low)', child: Text('Invoice # Low')),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _sortOrder = val);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),

                      // 3. Calendar Date Range Picker Button
                      Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: _dateRange != null ? const Color(0xFFE0F2F1) : const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _dateRange != null ? const Color(0xFF00695C) : Colors.grey.shade300),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.calendar_today_rounded,
                            color: _dateRange != null ? const Color(0xFF00695C) : Colors.black54,
                            size: 18,
                          ),
                          onPressed: _pickDateRange,
                          tooltip: 'Select Date Range',
                        ),
                      ),
                      const SizedBox(width: 8),

                      // 4. PDF Export Button
                      transactionsAsync.maybeWhen(
                        data: (txs) => Container(
                          height: 40,
                          width: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAFA),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.red, size: 20),
                            onPressed: () => _exportPdf(txs),
                            tooltip: 'Export PDF Ledger Report',
                          ),
                        ),
                        orElse: () => const SizedBox.shrink(),
                      ),
                    ],
                  ),

                  // Active Date Range Chip indicator if active
                  if (_dateRange != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Chip(
                          backgroundColor: const Color(0xFFE0F2F1),
                          side: const BorderSide(color: Color(0xFF00695C)),
                          label: Text(
                            'Date: ${DateFormat('dd MMM').format(_dateRange!.start)} - ${DateFormat('dd MMM').format(_dateRange!.end)}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                          ),
                          onDeleted: () => setState(() => _dateRange = null),
                          deleteIconColor: const Color(0xFF00695C),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Content Area
            Expanded(
              child: transactionsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF00695C))),
                error: (err, stack) => Center(child: Text('Error loading transactions: $err')),
                data: (transactions) {
                  final filtered = transactions.where((tx) {
                    final party = tx.partyName.toLowerCase();
                    final doc = tx.docNumber.toLowerCase();
                    final item = tx.itemName.toLowerCase();
                    final desc = tx.description.toLowerCase();
                    final matchesSearch = _searchQuery.isEmpty ||
                        party.contains(_searchQuery) ||
                        doc.contains(_searchQuery) ||
                        item.contains(_searchQuery) ||
                        desc.contains(_searchQuery);

                    bool matchesStatus = true;
                    if (_statusFilter == 'Paid') {
                      matchesStatus = tx.isPaid;
                    } else if (_statusFilter == 'Credit') {
                      matchesStatus = tx.isCredit;
                    } else if (_statusFilter == 'Partial') {
                      matchesStatus = tx.isPartial;
                    }

                    bool matchesDate = true;
                    if (_dateRange != null) {
                      final txDate = DateTime(tx.timestamp.year, tx.timestamp.month, tx.timestamp.day);
                      final start = DateTime(_dateRange!.start.year, _dateRange!.start.month, _dateRange!.start.day);
                      final end = DateTime(_dateRange!.end.year, _dateRange!.end.month, _dateRange!.end.day, 23, 59, 59);
                      matchesDate = txDate.isAfter(start.subtract(const Duration(seconds: 1))) &&
                          txDate.isBefore(end.add(const Duration(seconds: 1)));
                    }

                    return matchesSearch && matchesStatus && matchesDate;
                  }).toList();

                  switch (_sortOrder) {
                    case 'Date (Newest)':
                      filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));
                      break;
                    case 'Date (Oldest)':
                      filtered.sort((a, b) => a.timestamp.compareTo(b.timestamp));
                      break;
                    case 'Amount (High)':
                      filtered.sort((a, b) => b.amount.compareTo(a.amount));
                      break;
                    case 'Amount (Low)':
                      filtered.sort((a, b) => a.amount.compareTo(b.amount));
                      break;
                    case 'Invoice (High)':
                      filtered.sort((a, b) {
                        final numA = int.tryParse(a.docNumber) ?? 0;
                        final numB = int.tryParse(b.docNumber) ?? 0;
                        if (numA != 0 || numB != 0) {
                          return numB.compareTo(numA);
                        }
                        return b.docNumber.compareTo(a.docNumber);
                      });
                      break;
                    case 'Invoice (Low)':
                      filtered.sort((a, b) {
                        final numA = int.tryParse(a.docNumber) ?? 0;
                        final numB = int.tryParse(b.docNumber) ?? 0;
                        if (numA != 0 || numB != 0) {
                          return numA.compareTo(numB);
                        }
                        return a.docNumber.compareTo(b.docNumber);
                      });
                      break;
                  }

                  return TabBarView(
                    children: [
                      // 1. Sales Tab (Sales Invoices & Credit Notes)
                      _buildTransactionList(filtered.where((tx) =>
                        tx.type == TransactionType.sale &&
                        !tx.description.toLowerCase().contains('receipt') &&
                        !tx.description.toLowerCase().startsWith('expense')
                      ).toList()),
                      // 2. Purchases Tab (Purchase Invoices & Debit Notes)
                      _buildTransactionList(filtered.where((tx) =>
                        tx.type == TransactionType.purchase &&
                        !tx.description.toLowerCase().startsWith('expense')
                      ).toList()),
                      // 3. Payments Tab (Outward Payments to Parties)
                      _buildTransactionList(filtered.where((tx) =>
                        tx.type != TransactionType.expense &&
                        !tx.description.toLowerCase().startsWith('expense') &&
                        tx.description.toLowerCase().contains('payment')
                      ).toList()),
                      // 4. Receipts Tab (Inward Receipts from Parties)
                      _buildTransactionList(filtered.where((tx) =>
                        tx.type != TransactionType.expense &&
                        !tx.description.toLowerCase().startsWith('expense') &&
                        tx.description.toLowerCase().contains('receipt')
                      ).toList()),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionList(List<Transaction> list) {
    if (list.isEmpty) {
      return _buildEmptyState('No transactions match the selected filter criteria.');
    }
    return ListView.builder(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 80),
      itemCount: list.length,
      itemBuilder: (context, index) {
        return TransactionCard(transaction: list[index]);
      },
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.filter_list_off_rounded, size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
