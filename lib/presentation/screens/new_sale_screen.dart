import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/party.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/transaction.dart';
import '../providers.dart';
import 'add_party_screen.dart';
import 'add_product_screen.dart';

enum TransactionEntryMode { sale, purchase, payment, receipt }

class SaleItemEntry {
  final TextEditingController productController;
  final TextEditingController unitPriceController;
  final TextEditingController qtyController;
  final FocusNode productFocusNode;
  Product? selectedProduct;
  bool showProductDropdown;
  int qty;
  double unitPrice;

  SaleItemEntry({
    String initialProductName = '',
    double initialUnitPrice = 0.0,
    int initialQty = 1,
    this.selectedProduct,
  })  : productController = TextEditingController(text: initialProductName),
        unitPriceController = TextEditingController(
          text: initialUnitPrice > 0
              ? (initialUnitPrice == initialUnitPrice.roundToDouble()
                  ? initialUnitPrice.toInt().toString()
                  : initialUnitPrice.toString())
              : '',
        ),
        qtyController = TextEditingController(text: initialQty > 0 ? initialQty.toString() : '1'),
        productFocusNode = FocusNode(),
        showProductDropdown = false,
        qty = initialQty > 0 ? initialQty : 1,
        unitPrice = initialUnitPrice;

  double get total => unitPrice * qty;

  void dispose() {
    productController.dispose();
    unitPriceController.dispose();
    qtyController.dispose();
    productFocusNode.dispose();
  }
}

class NewSaleScreen extends ConsumerStatefulWidget {
  final TransactionEntryMode entryMode;
  final Transaction? transaction;

  const NewSaleScreen({
    super.key,
    this.entryMode = TransactionEntryMode.sale,
    this.transaction,
  });

  @override
  ConsumerState<NewSaleScreen> createState() => _NewSaleScreenState();
}

class _NewSaleScreenState extends ConsumerState<NewSaleScreen> {
  late bool isInvoice;
  double _paidAmount = 0.0;
  bool _roundOff = false;

  Party? _selectedParty;
  bool _showPartyDropdown = false;
  final _partyFocusNode = FocusNode();

  final List<SaleItemEntry> _saleItems = [];

  final _docNumberController = TextEditingController(text: "");
  final _partyController = TextEditingController();
  final _partyPhoneController = TextEditingController();
  final _paidAmountController = TextEditingController(text: "0");
  final _directAmountController = TextEditingController();
  final _narrationController = TextEditingController();

  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    isInvoice = widget.transaction != null ? !widget.transaction!.isCreditNote : true;

    if (widget.transaction != null) {
      final tx = widget.transaction!;
      _docNumberController.text = tx.docNumber;
      _partyController.text = tx.partyName;
      _partyPhoneController.text = tx.partyPhone;
      _directAmountController.text = tx.amount.toString();
      _paidAmount = tx.paidAmount;
      _paidAmountController.text = _paidAmount.toString();
      _selectedDate = tx.timestamp;

      if (tx.description.contains('•')) {
        final parts = tx.description.split('•');
        if (parts.length > 1) {
          _narrationController.text = parts.sublist(1).join('•').trim();
        }
      }

      if (tx.displayItems.isNotEmpty) {
        for (var item in tx.displayItems) {
          _saleItems.add(SaleItemEntry(
            initialProductName: item.productName,
            initialUnitPrice: item.unitPrice,
            initialQty: item.quantity,
          ));
        }
      } else {
        _saleItems.add(SaleItemEntry(
          initialProductName: tx.itemName,
          initialUnitPrice: tx.unitPrice > 0 ? tx.unitPrice : tx.amount,
          initialQty: tx.quantity > 0 ? tx.quantity : 1,
        ));
      }
    } else {
      _saleItems.add(SaleItemEntry());
    }

    _directAmountController.addListener(() {
      setState(() {});
    });

    _paidAmountController.addListener(() {
      setState(() {
        _paidAmount = double.tryParse(_paidAmountController.text) ?? 0.0;
      });
    });

    _partyFocusNode.addListener(() {
      if (!_partyFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) setState(() => _showPartyDropdown = false);
        });
      }
    });
  }

  @override
  void dispose() {
    _partyFocusNode.dispose();
    _docNumberController.dispose();
    _partyController.dispose();
    _partyPhoneController.dispose();
    _paidAmountController.dispose();
    _directAmountController.dispose();
    _narrationController.dispose();
    for (var item in _saleItems) {
      item.dispose();
    }
    super.dispose();
  }

  void _addNewItemCard() {
    setState(() {
      _saleItems.add(SaleItemEntry());
    });
  }

  void _removeItemCard(int index) {
    if (_saleItems.length > 1) {
      setState(() {
        final removed = _saleItems.removeAt(index);
        removed.dispose();
      });
    }
  }

  double get _grandTotal {
    if (widget.entryMode == TransactionEntryMode.payment || widget.entryMode == TransactionEntryMode.receipt) {
      return double.tryParse(_directAmountController.text) ?? 0.0;
    }

    double sum = 0.0;
    for (var item in _saleItems) {
      sum += item.total;
    }
    if (_roundOff) {
      return sum.roundToDouble();
    }
    return sum;
  }

  Future<void> _completeTransaction() async {
    try {
      final partyName = _partyController.text.trim().isNotEmpty
          ? _partyController.text.trim()
          : (_selectedParty?.name ?? "General Party");

      final partyPhone = _partyPhoneController.text.trim().isNotEmpty
          ? _partyPhoneController.text.trim()
          : (_selectedParty?.phone ?? "9876543210");

      String productName = "General Item";
      if (_saleItems.isNotEmpty) {
        final cleanNames = _saleItems.map((item) {
          final name = item.productController.text.trim().isNotEmpty
              ? item.productController.text.trim()
              : (item.selectedProduct?.name ?? "General Item");
          return name.replaceAll(RegExp(r'\s*\(\+\d+\s*items?\)', caseSensitive: false), '').trim();
        }).where((n) => n.isNotEmpty).toList();

        if (cleanNames.isNotEmpty) {
          productName = cleanNames.first;
        }
      }

      final docNum = _docNumberController.text.trim();

      TransactionType type;
      String desc = "";

      switch (widget.entryMode) {
        case TransactionEntryMode.sale:
          type = TransactionType.sale;
          desc = isInvoice ? 'Sale: $productName - $partyName' : 'Credit Note: $partyName';
          break;
        case TransactionEntryMode.purchase:
          type = TransactionType.purchase;
          desc = isInvoice ? 'Purchase: $productName - $partyName' : 'Debit Note: $partyName';
          break;
        case TransactionEntryMode.payment:
          type = TransactionType.expense;
          desc = 'Payment to: $partyName';
          break;
        case TransactionEntryMode.receipt:
          type = TransactionType.sale;
          desc = 'Receipt from: $partyName';
          break;
      }

      if (_narrationController.text.trim().isNotEmpty) {
        desc = '$desc • ${_narrationController.text.trim()}';
      }

      final isEditing = widget.transaction != null;

      final List<TransactionItem> txItems = _saleItems.map((item) {
        final name = item.productController.text.trim().isNotEmpty
            ? item.productController.text.trim()
            : (item.selectedProduct?.name ?? "General Item");
        final cleanName = name.replaceAll(RegExp(r'\s*\(\+\d+\s*items?\)', caseSensitive: false), '').trim();
        return TransactionItem(
          productName: cleanName.isNotEmpty ? cleanName : "General Item",
          quantity: item.qty > 0 ? item.qty : 1,
          unitPrice: item.unitPrice,
        );
      }).toList();

      final tx = Transaction(
        id: isEditing ? widget.transaction!.id : const Uuid().v4(),
        amount: _grandTotal,
        type: type,
        timestamp: _selectedDate,
        description: desc,
        partnerId: 'current_user',
        docNumber: docNum,
        isCreditNote: widget.entryMode == TransactionEntryMode.sale && !isInvoice,
        partyName: partyName,
        partyPhone: partyPhone,
        itemName: productName,
        quantity: _saleItems.isNotEmpty ? _saleItems.first.qty : 1,
        unitPrice: _saleItems.isNotEmpty ? _saleItems.first.unitPrice : _grandTotal,
        paidAmount: _paidAmount,
        orderStatus: 'COMPLETE',
        items: txItems,
      );

      if (isEditing && widget.transaction != null) {
        // Reverse old stock movements before updating to new transaction items
        final oldTx = widget.transaction!;
        final oldIsPurchase = oldTx.type == TransactionType.purchase;
        final oldIsSale = oldTx.type == TransactionType.sale;

        if (oldIsPurchase || oldIsSale) {
          final invRepo = ref.read(inventoryRepositoryProvider);
          final refStr = oldTx.docNumber.isNotEmpty
              ? (oldIsPurchase ? 'BILL#${oldTx.docNumber}' : 'INV#${oldTx.docNumber}')
              : 'TX#${oldTx.id}';

          for (var item in oldTx.displayItems) {
            final reverseQty = oldIsPurchase ? -item.quantity : item.quantity;
            await invRepo.reverseStockMovement(
              productName: item.productName,
              reverseQuantityChange: reverseQty,
              reference: refStr,
            );
          }
        }

        await ref.read(splitTradeRepositoryProvider).updateTransaction(tx).timeout(const Duration(seconds: 5));
      } else {
        await ref.read(splitTradeRepositoryProvider).addTransaction(tx).timeout(const Duration(seconds: 5));

        if (_paidAmount > 0) {
          final isSale = widget.entryMode == TransactionEntryMode.sale;
          final isPurchase = widget.entryMode == TransactionEntryMode.purchase;

          if (isSale || isPurchase) {
            final autoTx = Transaction(
              id: const Uuid().v4(),
              amount: _paidAmount,
              type: isSale ? TransactionType.sale : TransactionType.expense,
              timestamp: _selectedDate,
              description: isSale
                  ? 'Receipt from: $partyName (Initial Payment for Invoice ${docNum.isNotEmpty ? "#$docNum" : ""})'
                  : 'Payment to: $partyName (Initial Payment for Bill ${docNum.isNotEmpty ? "#$docNum" : ""})',
              partnerId: 'current_user',
              docNumber: docNum,
              partyName: partyName,
              partyPhone: partyPhone,
              itemName: 'Payment Received',
              quantity: 1,
              unitPrice: _paidAmount,
              paidAmount: _paidAmount,
              orderStatus: 'COMPLETE',
            );
            await ref.read(splitTradeRepositoryProvider).addTransaction(autoTx).timeout(const Duration(seconds: 3));
          }
        }
      }

      // Auto-record stock movements for each item entry
      if (widget.entryMode == TransactionEntryMode.sale || widget.entryMode == TransactionEntryMode.purchase) {
        final isPurchase = widget.entryMode == TransactionEntryMode.purchase;
        final invRepo = ref.read(inventoryRepositoryProvider);
        final refStr = docNum.isNotEmpty ? (isPurchase ? 'BILL#$docNum' : 'INV#$docNum') : 'TX#${tx.id}';

        for (var item in _saleItems) {
          final prodName = item.productController.text.trim().isNotEmpty
              ? item.productController.text.trim()
              : (item.selectedProduct?.name ?? "");
          if (prodName.isEmpty) continue;

          final cleanName = prodName.replaceAll(RegExp(r'\s*\(\+\d+\s*items?\)', caseSensitive: false), '').trim();
          final prodId = item.selectedProduct?.id ?? "";
          final qtyChange = isPurchase ? item.qty : -item.qty;

          await invRepo.recordStockMovement(
            productId: prodId,
            productName: cleanName,
            quantityChanged: qtyChange,
            unitPrice: item.unitPrice,
            reference: refStr,
            description: isPurchase ? 'Purchase from $partyName' : 'Sale to $partyName',
            timestamp: _selectedDate,
          );
        }
      }

      ref.invalidate(transactionsProvider);
      ref.invalidate(productsProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_getScreenTitle()} ${isEditing ? "updated" : "created"} successfully!'),
            backgroundColor: const Color(0xFF00695C),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving entry: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  String _getScreenTitle() {
    switch (widget.entryMode) {
      case TransactionEntryMode.sale:
        return isInvoice ? 'New Sale' : 'New Credit Note';
      case TransactionEntryMode.purchase:
        return isInvoice ? 'New Purchase' : 'New Debit Note';
      case TransactionEntryMode.payment:
        return 'New Payment';
      case TransactionEntryMode.receipt:
        return 'New Receipt';
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final partiesAsync = ref.watch(partiesProvider);

    final List<Product> productsList = productsAsync.maybeWhen(data: (list) => list, orElse: () => []);
    final List<Party> partiesList = partiesAsync.maybeWhen(data: (list) => list, orElse: () => []);

    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
    final showProductEntry = widget.entryMode == TransactionEntryMode.sale || widget.entryMode == TransactionEntryMode.purchase;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00695C),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.transaction != null ? 'Edit ${_getScreenTitle()}' : _getScreenTitle(),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 20),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Mode Toggle (Invoice vs Credit Note)
            if (widget.entryMode == TransactionEntryMode.sale || widget.entryMode == TransactionEntryMode.purchase)
              Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2F1),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildToggleButton(
                        text: widget.entryMode == TransactionEntryMode.sale ? 'Invoice' : 'Bill',
                        selected: isInvoice,
                        onTap: () => setState(() => isInvoice = true),
                      ),
                      _buildToggleButton(
                        text: widget.entryMode == TransactionEntryMode.sale ? 'Credit Note' : 'Debit Note',
                        selected: !isInvoice,
                        onTap: () => setState(() => isInvoice = false),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // Document Details Card
            _buildCardWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Invoice Details', Icons.description_rounded),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _docNumberController,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            labelText: widget.entryMode == TransactionEntryMode.purchase ? 'Bill No.' : 'Invoice No.',
                            hintText: 'e.g. 1024',
                            filled: true,
                            fillColor: const Color(0xFFFAFAFA),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                              builder: (context, child) {
                                return Theme(
                                  data: ThemeData.light().copyWith(
                                    colorScheme: const ColorScheme.light(primary: Color(0xFF00695C)),
                                  ),
                                  child: child!,
                                );
                              },
                            );
                            if (date != null) {
                              setState(() => _selectedDate = date);
                            }
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Date',
                              filled: true,
                              fillColor: const Color(0xFFFAFAFA),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(DateFormat('dd MMM yyyy').format(_selectedDate), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                const Icon(Icons.calendar_today_rounded, size: 16, color: Color(0xFF00695C)),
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

            // Party Selection Card
            _buildCardWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSectionHeader('Party Selection', Icons.person_search_rounded),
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
                        icon: const Icon(Icons.person_add_rounded, size: 16, color: Color(0xFF00695C)),
                        label: const Text(
                          '+ Add Party',
                          style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold, fontSize: 12),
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
                      prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF00695C)),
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
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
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

            // Product Entry Cards (1 Card Per Item)
            if (showProductEntry) ...[
              for (int i = 0; i < _saleItems.length; i++) ...[
                _buildProductEntryItemCard(
                  itemIndex: i,
                  item: _saleItems[i],
                  productsList: productsList,
                  canDelete: _saleItems.length > 1,
                ),
                const SizedBox(height: 12),
              ],

              // Add Another Item Button
              InkWell(
                onTap: _addNewItemCard,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2F1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF80CBC4)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.add_circle_outline_rounded, size: 20, color: Color(0xFF00695C)),
                      SizedBox(width: 8),
                      Text(
                        '⊕ Add Another Item Entry',
                        style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ] else ...[
              _buildCardWrapper(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader('Amount Entry', Icons.account_balance_wallet_rounded),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _directAmountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        labelText: 'Amount (₹)',
                        hintText: '0.00',
                        filled: true,
                        fillColor: const Color(0xFFFAFAFA),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Summary Card (Grand Total & Round Off)
            _buildCardWrapper(
              color: const Color(0xFF004D40),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Grand Total', style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600)),
                      Text(
                        currencyFormat.format(_grandTotal),
                        style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white24, height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Round Off Total', style: TextStyle(color: Colors.white, fontSize: 14)),
                      Switch(
                        value: _roundOff,
                        activeColor: Colors.greenAccent,
                        onChanged: (val) {
                          setState(() => _roundOff = val);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Paid Amount Input (For Credit/Partial tracking)
                  if (widget.entryMode == TransactionEntryMode.sale || widget.entryMode == TransactionEntryMode.purchase) ...[
                    TextField(
                      controller: _paidAmountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        labelText: widget.entryMode == TransactionEntryMode.sale ? 'Paid Amount Received (₹)' : 'Paid Amount Given (₹)',
                        labelStyle: const TextStyle(color: Colors.white70),
                        hintText: '0.00',
                        hintStyle: const TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.1),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.3))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.3))),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.greenAccent, width: 1.8)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Balance Credit: ${currencyFormat.format((_grandTotal - _paidAmount) > 0 ? (_grandTotal - _paidAmount) : 0)}',
                          style: const TextStyle(color: Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          _paidAmount >= _grandTotal ? '🟢 FULLY PAID' : (_paidAmount > 0 ? '🟡 PARTIAL CREDIT' : '🔴 FULL CREDIT'),
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Narration Card
            _buildCardWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Notes & Narration (Optional)', Icons.notes_rounded),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _narrationController,
                    maxLines: 2,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'e.g. Terms, delivery notes, vehicle number...',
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

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _completeTransaction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00695C),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  elevation: 4,
                ),
                icon: const Icon(Icons.check_circle_rounded, color: Colors.white),
                label: Text(
                  widget.transaction != null ? 'UPDATE TRANSACTION' : 'SAVE TRANSACTION',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildProductEntryItemCard({
    required int itemIndex,
    required SaleItemEntry item,
    required List<Product> productsList,
    required bool canDelete,
  }) {
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

    return _buildCardWrapper(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSectionHeader('Product Entry #${itemIndex + 1}', Icons.inventory_2_rounded),
              Row(
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddProductScreen(
                            initialName: item.productController.text.trim(),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_box_rounded, size: 15, color: Color(0xFF00695C)),
                    label: const Text(
                      '+ New Item',
                      style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                  if (canDelete) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                      onPressed: () => _removeItemCard(itemIndex),
                      tooltip: 'Remove Item #${itemIndex + 1}',
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Product Search / Selector Field
          TextField(
            controller: item.productController,
            focusNode: item.productFocusNode,
            onChanged: (text) {
              setState(() {
                item.showProductDropdown = true;
              });
            },
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF00695C)),
              suffixIcon: item.productController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        setState(() {
                          item.productController.clear();
                          item.selectedProduct = null;
                        });
                      },
                    )
                  : null,
              hintText: 'Select or Search Product',
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
              filled: true,
              fillColor: const Color(0xFFFAFAFA),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
            ),
          ),
          if (item.showProductDropdown) ...[
            const SizedBox(height: 6),
            _buildProductDropdownMenuForItem(item, productsList),
          ],
          const SizedBox(height: 12),

          // Price & Qty Row
          Row(
            children: [
              // Unit Price Input
              Expanded(
                flex: 3,
                child: TextField(
                  controller: item.unitPriceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (val) {
                    setState(() {
                      item.unitPrice = double.tryParse(val) ?? 0.0;
                    });
                  },
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    labelText: 'Unit Price (₹)',
                    hintText: '0.00',
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    floatingLabelBehavior: FloatingLabelBehavior.auto,
                    filled: true,
                    fillColor: const Color(0xFFFAFAFA),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Quantity Controls
              Expanded(
                flex: 3,
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFA),
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () {
                          if (item.qty > 1) {
                            setState(() {
                              item.qty--;
                              item.qtyController.text = item.qty.toString();
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.remove, size: 16, color: Colors.black87),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: item.qtyController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF00695C)),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                            border: InputBorder.none,
                          ),
                          onChanged: (val) {
                            final parsed = int.tryParse(val);
                            if (parsed != null && parsed > 0) {
                              setState(() {
                                item.qty = parsed;
                              });
                            } else if (val.isEmpty) {
                              setState(() {
                                item.qty = 1;
                              });
                            }
                          },
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          setState(() {
                            item.qty++;
                            item.qtyController.text = item.qty.toString();
                          });
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.add, size: 16, color: Color(0xFF00695C)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Item Total Indicator Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2F1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Item Total: ${currencyFormat.format(item.total)}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF004D40)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductDropdownMenuForItem(SaleItemEntry item, List<Product> products) {
    final query = item.productController.text.toLowerCase().trim();
    final matching = products.where((p) => p.name.toLowerCase().contains(query)).toList();

    if (matching.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Text('No product found. Type name to add dynamic item.', style: TextStyle(fontSize: 12, color: Colors.grey)),
      );
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 180),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF00695C)),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3))],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: matching.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, idx) {
          final p = matching[idx];
          final price = widget.entryMode == TransactionEntryMode.purchase ? p.purchasePrice : p.sellingPrice;

          return ListTile(
            dense: true,
            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: Text('Stock: ${p.currentStock} Units • Rate: ₹$price', style: const TextStyle(fontSize: 11)),
            onTap: () {
              setState(() {
                item.selectedProduct = p;
                item.productController.text = p.name;
                item.unitPrice = price;
                item.unitPriceController.text = price == price.roundToDouble() ? price.toInt().toString() : price.toString();
                item.showProductDropdown = false;
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildPartyDropdownMenu(List<Party> parties) {
    final query = _partyController.text.toLowerCase().trim();
    final matching = parties.where((p) => p.name.toLowerCase().contains(query) || p.phone.contains(query)).toList();

    if (matching.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Text('No party found. Type name to add new party.', style: TextStyle(fontSize: 12, color: Colors.grey)),
      );
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 180),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF00695C)),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3))],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: matching.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, idx) {
          final party = matching[idx];
          return ListTile(
            dense: true,
            title: Text(party.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: Text(party.phone, style: const TextStyle(fontSize: 11)),
            onTap: () {
              setState(() {
                _selectedParty = party;
                _partyController.text = party.name;
                _partyPhoneController.text = party.phone;
                _showPartyDropdown = false;
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildCardWrapper({required Widget child, Color? color}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF00695C)),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF00695C))),
      ],
    );
  }

  Widget _buildToggleButton({required String text, required bool selected, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF00695C) : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF00695C),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
