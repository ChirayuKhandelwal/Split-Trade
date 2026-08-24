import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/party.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/staff_member.dart';
import '../providers.dart';
import '../widgets/add_expense_dialog.dart';
import '../widgets/add_staff_dialog.dart';
import '../widgets/manage_categories_dialog.dart';
import 'add_party_screen.dart';
import 'party_details_screen.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  DateTime _attendanceDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    final initialTab = ref.read(reportsTabProvider);
    _tabController = TabController(length: 6, vsync: this, initialIndex: initialTab);
    _searchController.addListener(() {
      ref.read(partySearchQueryProvider.notifier).setQuery(_searchController.text);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(reportsTabProvider, (previous, next) {
      if (_tabController.index != next) {
        _tabController.animateTo(next);
      }
    });
    final NumberFormat currencyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      body: Column(
        children: [
          // Header Container with Gradient background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF004D40), Color(0xFF00695C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: Text(
                      'Reports & Analytics',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    indicatorColor: const Color(0xFF80CBC4),
                    indicatorWeight: 3.5,
                    indicatorSize: TabBarIndicatorSize.label,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    labelStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.normal,
                    ),
                    tabs: const [
                      Tab(text: 'Overview'),
                      Tab(text: 'Parties'),
                      Tab(text: 'Cashbook'),
                      Tab(text: 'Timeline'),
                      Tab(text: 'Attendance'),
                      Tab(text: 'Expenses'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Overview Tab
                _buildComingSoonView(
                  title: 'Overview Analytics',
                  icon: Icons.analytics_outlined,
                ),

                // 2. Parties Tab
                _buildPartiesTab(currencyFormat),

                // 3. Cashbook Tab
                _buildComingSoonView(
                  title: 'Cashbook Report',
                  icon: Icons.menu_book_rounded,
                ),

                // 4. Timeline Tab
                _buildComingSoonView(
                  title: 'Timeline View',
                  icon: Icons.timeline_rounded,
                ),

                // 5. Attendance Tab
                _buildAttendanceTab(currencyFormat),

                // 6. Expenses Tab
                _buildExpenseTab(currencyFormat),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComingSoonView({required String title, required IconData icon}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2F1),
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(0, 150, 136, 0.1),
                    blurRadius: 16,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 56,
                color: const Color(0xFF00695C),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF263238),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFECB3),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Coming Soon',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFF6F00),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'We are building detailed analytical insights for your business. Stay tuned!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPartiesTab(NumberFormat currencyFormat) {
    final filterType = ref.watch(partyFilterTypeProvider);
    final filteredParties = ref.watch(filteredPartiesProvider);
    final partiesAsync = ref.watch(partiesProvider);

    return Stack(
      children: [
        Column(
          children: [
            // Search Bar & Filter Chips Container
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Column(
                children: [
                  // Search Bar
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by Name or Phone',
                      hintStyle: const TextStyle(color: Colors.black45, fontSize: 15),
                      prefixIcon: const Icon(Icons.search, color: Colors.black54),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      filled: true,
                      fillColor: Colors.white,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips
                  Row(
                    children: [
                      _buildFilterChip(
                        label: 'All',
                        isSelected: filterType == PartyFilterType.all,
                        onTap: () => ref.read(partyFilterTypeProvider.notifier).setFilter(PartyFilterType.all),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Customers',
                        isSelected: filterType == PartyFilterType.customer,
                        onTap: () => ref.read(partyFilterTypeProvider.notifier).setFilter(PartyFilterType.customer),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Suppliers',
                        isSelected: filterType == PartyFilterType.supplier,
                        onTap: () => ref.read(partyFilterTypeProvider.notifier).setFilter(PartyFilterType.supplier),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Parties List
            Expanded(
              child: partiesAsync.when(
                data: (_) {
                  if (filteredParties.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          const Text(
                            'No parties found.',
                            style: TextStyle(fontSize: 16, color: Colors.black54),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 80),
                    itemCount: filteredParties.length,
                    itemBuilder: (context, index) {
                      final party = filteredParties[index];
                      return _buildPartyCard(party, currencyFormat);
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF00695C))),
                error: (err, stack) => Center(child: Text('Error: $err')),
              ),
            ),
          ],
        ),

        // FAB to Add Party
        Positioned(
          right: 16,
          bottom: 24,
          child: FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddPartyScreen()),
              );
            },
            backgroundColor: const Color(0xFF00695C),
            icon: const Icon(Icons.person_add, color: Colors.white),
            label: const Text(
              'Add Party',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF00695C) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF00695C) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF475569),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildPartyCard(Party party, NumberFormat currencyFormat) {
    final bool isToReceive = party.balance > 0;
    final bool isToPay = party.balance < 0;
    final double absBalance = party.balance.abs();

    Color balanceColor = Colors.grey.shade600;
    String balanceText = 'Settled (₹0)';

    if (isToReceive) {
      balanceColor = Colors.green.shade700;
      balanceText = 'You Get ${currencyFormat.format(absBalance)}';
    } else if (isToPay) {
      balanceColor = Colors.red.shade700;
      balanceText = 'You Give ${currencyFormat.format(absBalance)}';
    }

    String typeBadgeText = 'Customer';
    Color typeBadgeBg = const Color(0xFFE0F2F1);
    Color typeBadgeTextColor = const Color(0xFF00695C);

    if (party.type == PartyType.supplier) {
      typeBadgeText = 'Supplier';
      typeBadgeBg = const Color(0xFFFFF3E0);
      typeBadgeTextColor = const Color(0xFFE65100);
    } else if (party.type == PartyType.both) {
      typeBadgeText = 'Both';
      typeBadgeBg = const Color(0xFFEDE7F6);
      typeBadgeTextColor = const Color(0xFF512DA8);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PartyDetailsScreen(party: party),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Avatar Circle
                CircleAvatar(
                  radius: 24,
                  backgroundColor: const Color(0xFF00695C).withOpacity(0.1),
                  child: Text(
                    party.name.isNotEmpty ? party.name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00695C),
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Party Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              party.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: typeBadgeBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              typeBadgeText,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: typeBadgeTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        party.phone.isNotEmpty ? party.phone : 'No Phone Number',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),

                // Balance Status
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      balanceText,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: balanceColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.black26,
                      size: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Fancy & Seamless Expenses Tab Redesign
  Widget _buildExpenseTab(NumberFormat currencyFormat) {
    final transactionsAsync = ref.watch(transactionsProvider);

    return Stack(
      children: [
        transactionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF00695C))),
          error: (err, stack) => Center(child: Text('Error: $err')),
          data: (transactions) {
            final expenses = transactions.where((tx) => tx.type == TransactionType.expense).toList();

            double totalExpenseAmount = 0;
            for (var e in expenses) {
              totalExpenseAmount += e.amount;
            }

            return Column(
              children: [
                // Top Header Controls Bar (Manage Categories & Add Expense)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.receipt_long_rounded, color: Color(0xFF00695C), size: 20),
                          SizedBox(width: 6),
                          Text(
                            'Business Expenses',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF00695C)),
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => const ManageCategoriesDialog(),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          side: const BorderSide(color: Color(0xFF00695C)),
                        ),
                        icon: const Icon(Icons.tune_rounded, size: 16, color: Color(0xFF00695C)),
                        label: const Text(
                          'Categories',
                          style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),

                // Hero Total Expenses Card
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFC62828), Color(0xFFE53935)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFC62828).withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 30),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TOTAL EXPENSES',
                              style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              currencyFormat.format(totalExpenseAmount),
                              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '${expenses.length} ${expenses.length == 1 ? "Record" : "Records"}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),

                // Expenses List View
                Expanded(
                  child: expenses.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey.shade300),
                              const SizedBox(height: 12),
                              Text(
                                'No expense records found.',
                                style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w600, fontSize: 15),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00695C),
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (context) => const AddExpenseDialog(),
                                  );
                                },
                                icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                                label: const Text('RECORD FIRST EXPENSE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 84),
                          itemCount: expenses.length,
                          itemBuilder: (context, index) {
                            final tx = expenses[index];
                            return _buildExpenseCard(context, tx, currencyFormat);
                          },
                        ),
                ),
              ],
            );
          },
        ),

        // Floating Action Button to Add Expense
        Positioned(
          right: 16,
          bottom: 24,
          child: ElevatedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const AddExpenseDialog(),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00695C),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 6,
            ),
            icon: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
            label: const Text(
              'ADD EXPENSE',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExpenseCard(BuildContext context, Transaction tx, NumberFormat currencyFormat) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Red Accent Status Line
              Container(width: 5, color: const Color(0xFFE53935)),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AddExpenseDialog(initialExpense: tx),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Row(
                      children: [
                        // Left Icon Circle
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEBEE),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.money_off_rounded, color: Color(0xFFE53935), size: 22),
                        ),
                        const SizedBox(width: 12),

                        // Title & Subtitle Info
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tx.partyName.isNotEmpty ? tx.partyName : tx.description,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF263238)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.calendar_today_rounded, size: 12, color: Colors.grey.shade600),
                                  const SizedBox(width: 4),
                                  Text(
                                    DateFormat('dd MMM yyyy').format(tx.timestamp),
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Amount & Quick Edit Button
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              currencyFormat.format(tx.amount),
                              style: const TextStyle(
                                color: Color(0xFFE53935),
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            IconButton(
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.edit_outlined, color: Color(0xFF00695C), size: 18),
                              tooltip: 'Edit Expense',
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => AddExpenseDialog(initialExpense: tx),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Attendance Tab Implementation
  Widget _buildAttendanceTab(NumberFormat currencyFormat) {
    final staffList = ref.watch(staffProvider);

    int presentCount = 0;
    int absentCount = 0;
    int halfDayCount = 0;
    int leaveCount = 0;

    for (var staff in staffList) {
      final status = ref.read(attendanceProvider.notifier).getStatus(staff.id, _attendanceDate);
      switch (status) {
        case AttendanceStatus.present:
          presentCount++;
          break;
        case AttendanceStatus.absent:
          absentCount++;
          break;
        case AttendanceStatus.halfDay:
          halfDayCount++;
          break;
        case AttendanceStatus.leave:
          leaveCount++;
          break;
      }
    }

    final totalStaff = staffList.length;
    final int presentPercentage = totalStaff > 0 ? (((presentCount + (halfDayCount * 0.5)) / totalStaff) * 100).round() : 0;
    final isToday = _attendanceDate.year == DateTime.now().year &&
        _attendanceDate.month == DateTime.now().month &&
        _attendanceDate.day == DateTime.now().day;

    return Stack(
      children: [
        Column(
          children: [
            // Top Date & Controls Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 3)),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      IconButton(
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.chevron_left_rounded, color: Color(0xFF00695C), size: 28),
                        onPressed: () {
                          setState(() => _attendanceDate = _attendanceDate.subtract(const Duration(days: 1)));
                        },
                      ),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _attendanceDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) setState(() => _attendanceDate = picked);
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded, size: 16, color: Color(0xFF00695C)),
                              const SizedBox(width: 6),
                              Text(
                                isToday ? 'Today (${DateFormat('dd MMM').format(_attendanceDate)})' : DateFormat('dd MMM yyyy').format(_attendanceDate),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF263238)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.chevron_right_rounded, color: Color(0xFF00695C), size: 28),
                        onPressed: () {
                          setState(() => _attendanceDate = _attendanceDate.add(const Duration(days: 1)));
                        },
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _showMonthlyAttendanceSummary(context, staffList, currencyFormat),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      side: const BorderSide(color: Color(0xFF00695C)),
                    ),
                    icon: const Icon(Icons.insights_rounded, size: 15, color: Color(0xFF00695C)),
                    label: const Text('Summary', style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
            ),

            // Hero Attendance Stats Card
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF004D40), Color(0xFF00695C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF00695C).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.people_alt_rounded, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text('DAILY ATTENDANCE STATS', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$presentPercentage% Attendance',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatBadge('Present', '$presentCount', Colors.greenAccent),
                      _buildStatBadge('Absent', '$absentCount', Colors.redAccent.shade100),
                      _buildStatBadge('Half Day', '$halfDayCount', Colors.amberAccent),
                      _buildStatBadge('Leave', '$leaveCount', Colors.lightBlueAccent),
                    ],
                  ),
                ],
              ),
            ),

            // Staff List View
            Expanded(
              child: staffList.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.badge_outlined, size: 60, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text('No staff members added yet.', style: TextStyle(color: Colors.grey.shade600, fontSize: 15, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00695C),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () {
                              showDialog(context: context, builder: (ctx) => const AddStaffDialog());
                            },
                            icon: const Icon(Icons.add_rounded, color: Colors.white),
                            label: const Text('ADD STAFF MEMBER', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 84),
                      itemCount: staffList.length,
                      itemBuilder: (context, index) {
                        final staff = staffList[index];
                        final currentStatus = ref.read(attendanceProvider.notifier).getStatus(staff.id, _attendanceDate);
                        return _buildStaffAttendanceCard(context, staff, currentStatus, currencyFormat);
                      },
                    ),
            ),
          ],
        ),

        // FAB to Add Staff
        Positioned(
          right: 16,
          bottom: 24,
          child: ElevatedButton.icon(
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => const AddStaffDialog(),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00695C),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 6,
            ),
            icon: const Icon(Icons.person_add_rounded, color: Colors.white, size: 20),
            label: const Text(
              'ADD STAFF',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatBadge(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildStaffAttendanceCard(BuildContext context, StaffMember staff, AttendanceStatus currentStatus, NumberFormat currencyFormat) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFF00695C).withOpacity(0.12),
                    child: Text(
                      staff.name.isNotEmpty ? staff.name[0].toUpperCase() : 'S',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF00695C), fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(staff.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B))),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFE0F2F1), borderRadius: BorderRadius.circular(6)),
                            child: Text(staff.role, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF00695C))),
                          ),
                          const SizedBox(width: 8),
                          Text('${currencyFormat.format(staff.dailySalary)}/day', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: Colors.grey, size: 20),
                onSelected: (val) {
                  if (val == 'edit') {
                    showDialog(context: context, builder: (ctx) => AddStaffDialog(initialStaff: staff));
                  } else if (val == 'delete') {
                    ref.read(staffProvider.notifier).deleteStaff(staff.id);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 18), SizedBox(width: 8), Text('Edit Staff')])),
                  PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, size: 18, color: Colors.red), SizedBox(width: 8), Text('Remove Staff', style: TextStyle(color: Colors.red))])),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildStatusButton('Present', AttendanceStatus.present, currentStatus, const Color(0xFF2E7D32), const Color(0xFFE8F5E9), () {
                ref.read(attendanceProvider.notifier).setStatus(staff.id, _attendanceDate, AttendanceStatus.present);
              }),
              const SizedBox(width: 6),
              _buildStatusButton('Absent', AttendanceStatus.absent, currentStatus, const Color(0xFFC62828), const Color(0xFFFFEBEE), () {
                ref.read(attendanceProvider.notifier).setStatus(staff.id, _attendanceDate, AttendanceStatus.absent);
              }),
              const SizedBox(width: 6),
              _buildStatusButton('Half Day', AttendanceStatus.halfDay, currentStatus, const Color(0xFFE65100), const Color(0xFFFFF3E0), () {
                ref.read(attendanceProvider.notifier).setStatus(staff.id, _attendanceDate, AttendanceStatus.halfDay);
              }),
              const SizedBox(width: 6),
              _buildStatusButton('Leave', AttendanceStatus.leave, currentStatus, const Color(0xFF1565C0), const Color(0xFFE3F2FD), () {
                ref.read(attendanceProvider.notifier).setStatus(staff.id, _attendanceDate, AttendanceStatus.leave);
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusButton(String label, AttendanceStatus status, AttendanceStatus currentStatus, Color activeColor, Color activeBg, VoidCallback onTap) {
    final isSelected = status == currentStatus;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isSelected ? activeColor : Colors.grey.shade300),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showMonthlyAttendanceSummary(BuildContext context, List<StaffMember> staffList, NumberFormat currencyFormat) {
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          builder: (context, scrollController) {
            return Container(
              padding: const EdgeInsets.all(20),
              child: ListView(
                controller: scrollController,
                children: [
                  Center(
                    child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Monthly Salary & Attendance (${DateFormat('MMMM yyyy').format(now)})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF00695C))),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const Divider(),
                  ...staffList.map((staff) {
                    int presentDays = 0;
                    int halfDays = 0;
                    int absentDays = 0;

                    for (int day = 1; day <= daysInMonth; day++) {
                      final date = DateTime(now.year, now.month, day);
                      final st = ref.read(attendanceProvider.notifier).getStatus(staff.id, date);
                      if (st == AttendanceStatus.present) presentDays++;
                      if (st == AttendanceStatus.halfDay) halfDays++;
                      if (st == AttendanceStatus.absent) absentDays++;
                    }

                    final payableDays = presentDays + (halfDays * 0.5);
                    final estimatedSalary = payableDays * staff.dailySalary;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(staff.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              const SizedBox(height: 4),
                              Text('P: $presentDays | HD: $halfDays | A: $absentDays', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(currencyFormat.format(estimatedSalary), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF00695C))),
                              const SizedBox(height: 2),
                              Text('$payableDays days payable', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
