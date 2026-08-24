import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/party.dart';
import '../providers.dart';

class AddPartyScreen extends ConsumerStatefulWidget {
  final Party? party;
  final String? initialName;

  const AddPartyScreen({super.key, this.party, this.initialName});

  @override
  ConsumerState<AddPartyScreen> createState() => _AddPartyScreenState();
}

class _AddPartyScreenState extends ConsumerState<AddPartyScreen> {
  final _formKey = GlobalKey<FormState>();

  PartyType _selectedType = PartyType.customer;
  bool _isReceivable = true; // True: You Will Receive (Paise Lene Hai), False: You Will Pay (Paise Dene Hai)

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _gstNumberController = TextEditingController();
  final _creditLimitController = TextEditingController();
  final _openingBalanceController = TextEditingController();

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialName != null && widget.initialName!.isNotEmpty) {
      _nameController.text = widget.initialName!;
    }
    if (widget.party != null) {
      final p = widget.party!;
      _selectedType = p.type;
      _nameController.text = p.name;
      _phoneController.text = p.phone;
      _companyNameController.text = p.companyName ?? '';
      _addressController.text = p.address ?? '';
      _gstNumberController.text = p.gstNumber ?? '';
      _creditLimitController.text = p.creditLimit != null && p.creditLimit! > 0 ? p.creditLimit.toString() : '';

      if (p.balance != 0) {
        _isReceivable = p.balance > 0;
        final absBal = p.balance.abs();
        _openingBalanceController.text = absBal == absBal.roundToDouble() ? absBal.toInt().toString() : absBal.toString();
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _companyNameController.dispose();
    _addressController.dispose();
    _gstNumberController.dispose();
    _creditLimitController.dispose();
    _openingBalanceController.dispose();
    super.dispose();
  }

  Future<void> _saveParty() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final double rawBalance = double.tryParse(_openingBalanceController.text.trim()) ?? 0.0;
      final double finalBalance = _isReceivable ? rawBalance : -rawBalance;
      final double? creditLimit = double.tryParse(_creditLimitController.text.trim());
      final isEditing = widget.party != null;

      final party = Party(
        id: isEditing ? widget.party!.id : const Uuid().v4(),
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        type: _selectedType,
        balance: finalBalance,
        createdAt: isEditing ? widget.party!.createdAt : DateTime.now(),
        companyName: _companyNameController.text.trim().isNotEmpty ? _companyNameController.text.trim() : null,
        address: _addressController.text.trim().isNotEmpty ? _addressController.text.trim() : null,
        gstNumber: _gstNumberController.text.trim().isNotEmpty ? _gstNumberController.text.trim().toUpperCase() : null,
        creditLimit: creditLimit,
      );

      if (isEditing) {
        await ref.read(partyRepositoryProvider).updateParty(party);
      } else {
        await ref.read(partyRepositoryProvider).addParty(party);
      }
      ref.invalidate(partiesProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Party "${party.name}" ${isEditing ? "updated" : "added"} successfully!'),
            backgroundColor: const Color(0xFF00695C),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving party: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteParty() async {
    if (widget.party == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Party', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete "${widget.party!.name}"?'),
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
        await ref.read(partyRepositoryProvider).deleteParty(widget.party!.id);
        ref.invalidate(partiesProvider);

        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Party "${widget.party!.name}" deleted successfully.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting party: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.party != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00695C),
        elevation: 0,
        title: Text(
          isEditing ? 'Edit Party' : 'Add Party',
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 20),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.white),
              tooltip: 'Delete Party',
              onPressed: _deleteParty,
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top Hero Header Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF004D40), Color(0xFF00695C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person_add_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEditing ? 'Modify Party Details' : 'Create Party Profile',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isEditing ? 'Update customer or supplier account' : 'Add Customer, Supplier or Business Partner',
                        style: const TextStyle(fontSize: 11, color: Colors.white70),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Form Card Container
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Party Type Choice Chips
                          const Text(
                            'Party Type *',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _buildTypeChip('Customer', PartyType.customer, Icons.person_rounded),
                              const SizedBox(width: 8),
                              _buildTypeChip('Supplier', PartyType.supplier, Icons.local_shipping_rounded),
                              const SizedBox(width: 8),
                              _buildTypeChip('Both', PartyType.both, Icons.import_export_rounded),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // 2. Name Field
                          TextFormField(
                            controller: _nameController,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                            decoration: InputDecoration(
                              labelText: 'Party Name *',
                              hintText: 'e.g. Ramesh Kumar / ABC Traders',
                              prefixIcon: const Icon(Icons.person_rounded, color: Color(0xFF00695C)),
                              filled: true,
                              fillColor: const Color(0xFFFAFAFA),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Please enter party name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          // 3. Phone Field
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            maxLength: 10,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              counterText: '',
                              labelText: 'Mobile Number *',
                              hintText: '10-digit mobile number',
                              prefixIcon: const Icon(Icons.phone_rounded, color: Color(0xFF00695C)),
                              filled: true,
                              fillColor: const Color(0xFFFAFAFA),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Please enter phone number';
                              }
                              if (val.trim().length < 10) {
                                return 'Please enter 10-digit phone number';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          // 4. Company Name Field
                          TextFormField(
                            controller: _companyNameController,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              labelText: 'Company / Business Name (Optional)',
                              prefixIcon: const Icon(Icons.business_rounded, color: Color(0xFF00695C)),
                              filled: true,
                              fillColor: const Color(0xFFFAFAFA),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // 5. Address Field
                          TextFormField(
                            controller: _addressController,
                            maxLines: 2,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              labelText: 'Address & City (Optional)',
                              prefixIcon: const Icon(Icons.location_on_rounded, color: Color(0xFF00695C)),
                              filled: true,
                              fillColor: const Color(0xFFFAFAFA),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // 6. GST Number & Credit Limit Row
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _gstNumberController,
                                  textCapitalization: TextCapitalization.characters,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                  decoration: InputDecoration(
                                    labelText: 'GSTIN (Optional)',
                                    prefixIcon: const Icon(Icons.receipt_long_rounded, color: Color(0xFF00695C), size: 18),
                                    filled: true,
                                    fillColor: const Color(0xFFFAFAFA),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _creditLimitController,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                  decoration: InputDecoration(
                                    labelText: 'Credit Limit (₹)',
                                    prefixIcon: const Icon(Icons.credit_score_rounded, color: Color(0xFF00695C), size: 18),
                                    filled: true,
                                    fillColor: const Color(0xFFFAFAFA),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // 7. Opening Balance Section with Receive / Pay Toggle
                          const Text(
                            'Opening Balance & Credit Status',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _openingBalanceController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                            decoration: InputDecoration(
                              labelText: 'Opening Balance Amount (₹)',
                              prefixText: '₹ ',
                              prefixStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                              filled: true,
                              fillColor: const Color(0xFFFAFAFA),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Balance Type Toggle Chips (Receive vs Pay)
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(child: Text('🟢 You Will Receive (Lene Hai)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                                  selected: _isReceivable,
                                  selectedColor: const Color(0xFF2E7D32),
                                  backgroundColor: const Color(0xFFE8F5E9),
                                  labelStyle: TextStyle(color: _isReceivable ? Colors.white : const Color(0xFF2E7D32)),
                                  onSelected: (val) {
                                    if (val) setState(() => _isReceivable = true);
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(child: Text('🔴 You Will Pay (Dene Hai)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                                  selected: !_isReceivable,
                                  selectedColor: const Color(0xFFC62828),
                                  backgroundColor: const Color(0xFFFFEBEE),
                                  labelStyle: TextStyle(color: !_isReceivable ? Colors.white : const Color(0xFFC62828)),
                                  onSelected: (val) {
                                    if (val) setState(() => _isReceivable = false);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Action Buttons (Delete & Save)
                    Row(
                      children: [
                        if (isEditing) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _deleteParty,
                              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 18),
                              label: const Text('DELETE', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13)),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 50),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                side: const BorderSide(color: Colors.red),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ? null : _saveParty,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00695C),
                              minimumSize: const Size(0, 50),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 4,
                            ),
                            icon: _isSaving
                                ? const SizedBox.shrink()
                                : const Icon(Icons.save_rounded, color: Colors.white, size: 20),
                            label: _isSaving
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : Text(
                                    isEditing ? 'UPDATE PARTY' : 'SAVE PARTY PROFILE',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.5),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeChip(String label, PartyType type, IconData icon) {
    final isSelected = _selectedType == type;

    return Expanded(
      child: ChoiceChip(
        avatar: Icon(icon, size: 16, color: isSelected ? Colors.white : const Color(0xFF00695C)),
        label: Text(
          label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : const Color(0xFF00695C)),
        ),
        selected: isSelected,
        selectedColor: const Color(0xFF00695C),
        backgroundColor: const Color(0xFFE0F2F1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        onSelected: (val) {
          if (val) setState(() => _selectedType = type);
        },
      ),
    );
  }
}
