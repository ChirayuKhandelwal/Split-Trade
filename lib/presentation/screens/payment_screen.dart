import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/party.dart';
import '../../domain/entities/transaction.dart';
import '../providers.dart';
import 'add_party_screen.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final Party? initialParty;
  final double? initialAmount;
  final String? initialDocNumber;
  final Transaction? transaction;

  const PaymentScreen({
    super.key,
    this.initialParty,
    this.initialAmount,
    this.initialDocNumber,
    this.transaction,
  });

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  Party? _selectedParty;
  bool _showPartyDropdown = false;
  final _partyFocusNode = FocusNode();

  final _docNumberController = TextEditingController(text: "");
  final _partyController = TextEditingController();
  final _amountController = TextEditingController();
  final _billRefController = TextEditingController();
  final _narrationController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String _paymentMode = 'Cash 💵';

  final List<String> _paymentModes = [
    'Cash 💵',
    'UPI / Online 📱',
    'Bank Transfer 🏦',
    'Cheque 📝',
  ];

  @override
  void initState() {
    super.initState();

    if (widget.transaction != null) {
      final tx = widget.transaction!;
      _docNumberController.text = tx.docNumber;
      _partyController.text = tx.partyName;
      _amountController.text = tx.amount.toStringAsFixed(2);
      _selectedDate = tx.timestamp;
      if (tx.description.contains('•')) {
        final parts = tx.description.split('•');
        _narrationController.text = parts.sublist(1).join('•').trim();
      }
    } else {
      if (widget.initialParty != null) {
        _selectedParty = widget.initialParty;
        _partyController.text = widget.initialParty!.name;
      }
      if (widget.initialAmount != null && widget.initialAmount! > 0) {
        _amountController.text = widget.initialAmount!.toStringAsFixed(2);
      }
      if (widget.initialDocNumber != null) {
        _billRefController.text = widget.initialDocNumber!;
      }
    }

    _partyFocusNode.addListener(() {
      setState(() {
        _showPartyDropdown = _partyFocusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _partyFocusNode.dispose();
    _docNumberController.dispose();
    _partyController.dispose();
    _amountController.dispose();
    _billRefController.dispose();
    _narrationController.dispose();
    super.dispose();
  }

  void _addQuickAmount(double value) {
    final current = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final updated = current + value;
    setState(() {
      _amountController.text = updated.toStringAsFixed(0);
    });
  }

  Future<void> _selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFC62828),
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      if (!mounted) return;
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDate),
      );

      setState(() {
        _selectedDate = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime?.hour ?? _selectedDate.hour,
          pickedTime?.minute ?? _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _savePayment() async {
    final partyName = _partyController.text.trim().isNotEmpty
        ? _partyController.text.trim()
        : (_selectedParty?.name ?? "General Party");
    final partyPhone = _selectedParty?.phone ?? "";
    final amt = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final paymentNo = _docNumberController.text.trim();
    final billRef = _billRefController.text.trim();

    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid paid amount!'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    String desc = 'Payment Out: $partyName ($_paymentMode)';
    if (billRef.isNotEmpty) {
      desc += ' • Against Bill #$billRef';
    }
    if (_narrationController.text.trim().isNotEmpty) {
      desc += ' • ${_narrationController.text.trim()}';
    }

    final isEditing = widget.transaction != null;

    final tx = Transaction(
      id: isEditing ? widget.transaction!.id : const Uuid().v4(),
      amount: amt,
      type: TransactionType.expense, // Expense type represents money going out
      timestamp: _selectedDate,
      description: desc,
      partnerId: 'current_user',
      docNumber: paymentNo.isNotEmpty ? paymentNo : 'PAY-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      partyName: partyName,
      partyPhone: partyPhone,
      itemName: 'Payment Out',
      quantity: 1,
      unitPrice: amt,
      paidAmount: amt,
      orderStatus: 'COMPLETE',
    );

    try {
      if (isEditing) {
        await ref.read(splitTradeRepositoryProvider).updateTransaction(tx);
      } else {
        await ref.read(splitTradeRepositoryProvider).addTransaction(tx);
      }

      // Update Party balance (paying party increases their balance towards positive/reduces our debt to supplier)
      if (_selectedParty != null) {
        final updatedParty = _selectedParty!.copyWith(
          balance: _selectedParty!.balance + amt,
        );
        await ref.read(partyRepositoryProvider).updateParty(updatedParty);
      } else if (partyName.isNotEmpty) {
        final parties = await ref.read(partyRepositoryProvider).getParties();
        final match = parties.where((p) => p.name.toLowerCase() == partyName.toLowerCase()).firstOrNull;
        if (match != null) {
          final updatedParty = match.copyWith(balance: match.balance + amt);
          await ref.read(partyRepositoryProvider).updateParty(updatedParty);
        }
      }

      ref.invalidate(partiesProvider);
      ref.invalidate(transactionsProvider);
      ref.invalidate(netProfitProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFC62828),
            behavior: SnackBarBehavior.floating,
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text('Payment Out of ₹${amt.toStringAsFixed(2)} saved successfully!')),
              ],
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving payment: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final partiesAsync = ref.watch(partiesProvider);
    final List<Party> partiesList = partiesAsync.maybeWhen(
      data: (list) => list,
      orElse: () => [],
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFFC62828),
        elevation: 0,
        title: Row(
          children: const [
            Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(
              'Payment Out (Paise Diye)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Red/Orange Banner Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFB71C1C), Color(0xFFE53935)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: const Color(0xFFB71C1C).withOpacity(0.25), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.call_made_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Money Paid Out (Paise Diye)',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Record payment to supplier or party',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Card 1: Payment Details
            _buildCardWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Payment Details', Icons.payments_rounded),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _docNumberController,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            labelText: 'Payment No.',
                            hintText: 'Payment No.',
                            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                            prefixIcon: const Icon(Icons.tag_rounded, color: Color(0xFFC62828), size: 20),
                            filled: true,
                            fillColor: const Color(0xFFFAFAFA),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFC62828), width: 1.8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: _selectDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAFAFA),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFFC62828)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Date & Time', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                                      Text(
                                        DateFormat('dd MMM, hh:mm a').format(_selectedDate),
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Card 2: Party Selection
            _buildCardWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSectionHeader('Supplier / Party', Icons.person_rounded),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddPartyScreen(
                                initialName: _partyController.text.trim(),
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.person_add_rounded, size: 16, color: Color(0xFFC62828)),
                        label: const Text(
                          '+ Add Party',
                          style: TextStyle(color: Color(0xFFC62828), fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _partyController,
                    focusNode: _partyFocusNode,
                    onChanged: (text) {
                      setState(() {
                        _showPartyDropdown = true;
                      });
                    },
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFFC62828)),
                      suffixIcon: _partyController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                setState(() {
                                  _partyController.clear();
                                  _selectedParty = null;
                                });
                              },
                            )
                          : null,
                      hintText: 'Search Party (Name / Phone)',
                      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                      filled: true,
                      fillColor: const Color(0xFFFAFAFA),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFC62828), width: 1.8)),
                    ),
                  ),
                  if (_showPartyDropdown) ...[
                    const SizedBox(height: 6),
                    _buildPartyDropdownMenu(partiesList),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Card 3: Amount Paid
            _buildCardWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Amount Paid (₹)', Icons.account_balance_wallet_rounded),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFC62828)),
                    decoration: InputDecoration(
                      prefixIcon: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Text('₹', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFC62828))),
                      ),
                      hintText: '0.00',
                      hintStyle: TextStyle(color: Colors.grey.shade300, fontSize: 22),
                      filled: true,
                      fillColor: const Color(0xFFFFEBEE),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFEF9A9A))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFEF9A9A))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFC62828), width: 2)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildQuickChip('+₹100', () => _addQuickAmount(100)),
                      _buildQuickChip('+₹500', () => _addQuickAmount(500)),
                      _buildQuickChip('+₹1,000', () => _addQuickAmount(1000)),
                      _buildQuickChip('+₹5,000', () => _addQuickAmount(5000)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Card 4: Payment Mode
            _buildCardWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Payment Mode', Icons.credit_card_rounded),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: _paymentModes.map((mode) {
                      final isSelected = _paymentMode == mode;
                      return ChoiceChip(
                        label: Text(
                          mode,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : const Color(0xFFC62828),
                            fontSize: 13,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: const Color(0xFFC62828),
                        backgroundColor: const Color(0xFFFFEBEE),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _paymentMode = mode;
                            });
                          }
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Card 5: Optional Details
            _buildCardWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Optional Details', Icons.notes_rounded),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _billRefController,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Against Bill No. (Optional)',
                      hintText: 'e.g. BILL-101',
                      prefixIcon: const Icon(Icons.description_outlined, color: Color(0xFFC62828), size: 20),
                      filled: true,
                      fillColor: const Color(0xFFFAFAFA),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _narrationController,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Remarks / Narration',
                      hintText: 'e.g. Paid via GPay to supplier',
                      prefixIcon: const Icon(Icons.edit_note_rounded, color: Color(0xFFC62828), size: 22),
                      filled: true,
                      fillColor: const Color(0xFFFAFAFA),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _savePayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC62828),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 4,
                ),
                icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                label: const Text(
                  'SAVE PAYMENT OUT',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 0.5),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickChip(String label, VoidCallback onTap) {
    return ActionChip(
      backgroundColor: const Color(0xFFFFEBEE),
      side: const BorderSide(color: Color(0xFFFFCDD2)),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFC62828), fontSize: 12)),
      onPressed: onTap,
    );
  }

  Widget _buildPartyDropdownMenu(List<Party> partiesList) {
    final rawQuery = _partyController.text.trim();
    final query = rawQuery.toLowerCase();

    final tokens = query.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final List<Party> filtered = query.isEmpty
        ? List<Party>.from(partiesList)
        : partiesList.where((party) {
            final searchTarget = '${party.name} ${party.phone} ${party.companyName ?? ''}'.toLowerCase();
            return tokens.every((token) => searchTarget.contains(token));
          }).toList();

    return Container(
      constraints: const BoxConstraints(maxHeight: 220),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, 4)),
        ],
      ),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 4),
        shrinkWrap: true,
        itemCount: filtered.length + 1,
        separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade200),
        itemBuilder: (context, index) {
          if (index < filtered.length) {
            final party = filtered[index];
            final bool isNegative = party.balance < 0;
            return ListTile(
              dense: true,
              title: Text(party.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: Text(party.phone, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isNegative ? Colors.red.shade50 : Colors.green.shade50,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '₹${party.balance.abs().toStringAsFixed(0)} ${isNegative ? "Dr" : "Cr"}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isNegative ? const Color(0xFFE53935) : const Color(0xFF2E7D32),
                  ),
                ),
              ),
              onTap: () {
                setState(() {
                  _selectedParty = party;
                  _partyController.text = party.name;
                  _showPartyDropdown = false;
                });
                _partyFocusNode.unfocus();
              },
            );
          } else {
            final label = rawQuery.isNotEmpty ? '+ Add "$rawQuery" as New Party' : '+ Add New Party';
            return Material(
              color: const Color(0xFFFFEBEE),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.person_add_rounded, color: Color(0xFFC62828), size: 20),
                title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFC62828), fontSize: 13)),
                subtitle: Text('Tap to create new party', style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                onTap: () {
                  setState(() {
                    _showPartyDropdown = false;
                  });
                  _partyFocusNode.unfocus();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddPartyScreen(initialName: rawQuery),
                    ),
                  );
                },
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildCardWrapper({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.03),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFFC62828)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color(0xFFC62828),
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
