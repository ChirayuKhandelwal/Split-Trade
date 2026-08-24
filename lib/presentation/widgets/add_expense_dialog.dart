import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/transaction.dart';
import '../providers.dart';

class AddExpenseDialog extends ConsumerStatefulWidget {
  final Transaction? initialExpense;

  const AddExpenseDialog({super.key, this.initialExpense});

  @override
  ConsumerState<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends ConsumerState<AddExpenseDialog> {
  late DateTime _selectedDate;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String? _selectedCategory;
  String _selectedPaymentMode = 'Cash';
  String? _attachedFileName;
  bool _isSaving = false;

  final List<String> _paymentModes = [
    'Cash',
    'UPI',
    'Bank Transfer',
    'Card',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialExpense != null) {
      final exp = widget.initialExpense!;
      _selectedDate = exp.timestamp;
      _amountController.text = exp.amount > 0
          ? (exp.amount == exp.amount.roundToDouble() ? exp.amount.toInt().toString() : exp.amount.toString())
          : '';
      _selectedCategory = exp.partyName.isNotEmpty ? exp.partyName : null;

      String desc = exp.description;
      if (desc.contains('[📎 Attachment: ')) {
        final attachStart = desc.indexOf('[📎 Attachment: ');
        final attachEnd = desc.indexOf(']', attachStart);
        if (attachEnd != -1) {
          _attachedFileName = desc.substring(attachStart + '[📎 Attachment: '.length, attachEnd);
          desc = desc.substring(0, attachStart).trim();
        }
      }

      for (var mode in _paymentModes) {
        if (desc.contains('• $mode')) {
          _selectedPaymentMode = mode;
          break;
        }
      }

      if (desc.contains(') - ')) {
        final parts = desc.split(') - ');
        if (parts.length > 1) {
          _notesController.text = parts.sublist(1).join(') - ').trim();
        }
      }
    } else {
      _selectedDate = DateTime.now();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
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
      setState(() => _selectedDate = picked);
    }
  }

  void _attachFile() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Wrap(
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Select Attachment Type',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF00695C)),
                title: const Text('Camera / Take Photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _attachedFileName = 'Receipt_Photo_${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}.jpg');
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Receipt photo attached!')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFF00695C)),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _attachedFileName = 'Expense_Bill_Image.png');
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Image attached!')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf, color: Color(0xFF00695C)),
                title: const Text('PDF / Document'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _attachedFileName = 'Tax_Invoice_Receipt.pdf');
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Document attached!')),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _deleteExpense() async {
    if (widget.initialExpense == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Expense', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to delete this expense transaction?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        if (widget.initialExpense!.id != null) {
          await ref.read(splitTradeRepositoryProvider).deleteTransaction(widget.initialExpense!.id!);
        }
        ref.invalidate(transactionsProvider);
        ref.invalidate(netProfitProvider);

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Expense deleted successfully!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting expense: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _saveExpense() async {
    final amountText = _amountController.text.trim();
    final double? amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid expense amount.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final categoryStr = _selectedCategory ?? 'General Expense';
      final notesStr = _notesController.text.trim();
      var desc = notesStr.isNotEmpty
          ? 'Expense ($categoryStr • $_selectedPaymentMode) - $notesStr'
          : 'Expense ($categoryStr • $_selectedPaymentMode)';

      if (_attachedFileName != null) {
        desc += ' [📎 Attachment: $_attachedFileName]';
      }

      final bool isEditing = widget.initialExpense != null;

      final tx = Transaction(
        id: isEditing ? widget.initialExpense!.id : const Uuid().v4(),
        amount: amount,
        type: TransactionType.expense,
        timestamp: _selectedDate,
        description: desc,
        partnerId: isEditing ? widget.initialExpense!.partnerId : 'current_user',
        docNumber: isEditing ? widget.initialExpense!.docNumber : 'EX',
        partyName: categoryStr,
        paidAmount: amount,
        orderStatus: 'COMPLETE',
      );

      if (isEditing) {
        await ref.read(splitTradeRepositoryProvider).updateTransaction(tx);
      } else {
        await ref.read(splitTradeRepositoryProvider).addTransaction(tx);
      }
      ref.invalidate(transactionsProvider);
      ref.invalidate(netProfitProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isEditing ? 'Expense updated successfully!' : 'Expense recorded successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving expense: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryItems = ref.watch(expenseCategoriesProvider);
    final List<String> dynamicCategoryOptions = [];

    for (var cat in categoryItems) {
      if (cat.subcategories.isEmpty) {
        dynamicCategoryOptions.add(cat.name);
      } else {
        for (var sub in cat.subcategories) {
          dynamicCategoryOptions.add('${cat.name} > $sub');
        }
      }
    }

    if (dynamicCategoryOptions.isEmpty) {
      dynamicCategoryOptions.add('General Expense');
    }

    final isEditing = widget.initialExpense != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gradient Top Banner Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF004D40), Color(0xFF00796B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isEditing ? 'Edit Expense' : 'Add Expense',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isEditing ? 'Modify expense transaction' : 'Record new business expense',
                              style: const TextStyle(fontSize: 11, color: Colors.white70),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        if (isEditing)
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                            tooltip: 'Delete Expense',
                            onPressed: _deleteExpense,
                          ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white70),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Amount Field
                    TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                      decoration: InputDecoration(
                        labelText: 'Amount (₹) *',
                        prefixText: '₹ ',
                        prefixStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                        filled: true,
                        fillColor: const Color(0xFFFAFAFA),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Date & Category Row
                    Row(
                      children: [
                        // Date Field
                        Expanded(
                          child: InkWell(
                            onTap: _pickDate,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFAFAFA),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFF00695C)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('Date', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                        const SizedBox(height: 2),
                                        Text(
                                          DateFormat('dd MMM yyyy').format(_selectedDate),
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Category Dropdown
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedCategory != null && dynamicCategoryOptions.contains(_selectedCategory)
                                ? _selectedCategory
                                : (dynamicCategoryOptions.isNotEmpty ? dynamicCategoryOptions.first : null),
                            isExpanded: true,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                            decoration: InputDecoration(
                              labelText: 'Category',
                              prefixIcon: const Icon(Icons.category_rounded, color: Color(0xFF00695C), size: 18),
                              filled: true,
                              fillColor: const Color(0xFFFAFAFA),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                            ),
                            items: dynamicCategoryOptions.map((c) {
                              return DropdownMenuItem(
                                value: c,
                                child: Text(
                                  c,
                                  style: const TextStyle(fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) => setState(() => _selectedCategory = val),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Payment Mode Chips Selector
                    const Text(
                      'Payment Mode',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: _paymentModes.map((mode) {
                        final isSelected = _selectedPaymentMode == mode;
                        return ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(mode, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : const Color(0xFF00695C))),
                          selected: isSelected,
                          selectedColor: const Color(0xFF00695C),
                          backgroundColor: const Color(0xFFE0F2F1),
                          onSelected: (val) {
                            if (val) setState(() => _selectedPaymentMode = mode);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Notes (Optional) Field
                    TextField(
                      controller: _notesController,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'Notes / Description (Optional)',
                        hintText: 'e.g. Office rent for August',
                        prefixIcon: const Icon(Icons.notes_rounded, color: Color(0xFF00695C)),
                        filled: true,
                        fillColor: const Color(0xFFFAFAFA),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Attachment Option
                    _attachedFileName == null
                        ? OutlinedButton.icon(
                            onPressed: _attachFile,
                            icon: const Icon(Icons.attach_file_rounded, color: Color(0xFF00695C), size: 18),
                            label: const Text('Attach Bill / Receipt Photo', style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold, fontSize: 13)),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 46),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              side: const BorderSide(color: Color(0xFF00695C)),
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2F1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFF00695C)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_rounded, color: Color(0xFF00695C), size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _attachedFileName!,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.cancel_rounded, color: Colors.redAccent, size: 20),
                                  onPressed: () => setState(() => _attachedFileName = null),
                                ),
                              ],
                            ),
                          ),
                    const SizedBox(height: 24),

                    // Action Buttons (Delete & Update/Save)
                    Row(
                      children: [
                        if (isEditing) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _deleteExpense,
                              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 18),
                              label: const Text('DELETE', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13)),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                side: const BorderSide(color: Colors.red),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveExpense,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00695C),
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 3,
                            ),
                            icon: _isSaving
                                ? const SizedBox.shrink()
                                : const Icon(Icons.save_rounded, color: Colors.white, size: 20),
                            label: _isSaving
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : Text(
                                    isEditing ? 'UPDATE EXPENSE' : 'SAVE EXPENSE',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.5),
                                  ),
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
      ),
    );
  }
}
