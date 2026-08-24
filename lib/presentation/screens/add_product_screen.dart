import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/product.dart';
import '../providers.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  final Product? product;
  final String? initialName;

  const AddProductScreen({super.key, this.product, this.initialName});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _categoryController = TextEditingController();
  final _purchasePriceController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _currentStockController = TextEditingController();
  final _minStockController = TextEditingController();
  final _barcodeController = TextEditingController();

  String? _selectedBrand;
  String? _selectedCategory;

  final List<String> _defaultBrands = ['General', 'Intex', 'Nilkamal', 'Godrej', 'Samsung', 'LG', 'Apple', 'Supreme'];
  final List<String> _defaultCategories = ['General', 'Furniture', 'Electronics', 'Home Appliances', 'Clothing', 'Groceries', 'Hardware'];

  @override
  void initState() {
    super.initState();
    if (widget.initialName != null && widget.initialName!.isNotEmpty) {
      _nameController.text = widget.initialName!;
    }

    if (widget.product != null) {
      final p = widget.product!;
      _nameController.text = p.name;
      _brandController.text = p.brand;
      _categoryController.text = p.category;
      _purchasePriceController.text = p.purchasePrice > 0 ? p.purchasePrice.toString() : '';
      _sellingPriceController.text = p.sellingPrice > 0 ? p.sellingPrice.toString() : '';
      _currentStockController.text = p.currentStock.toString();
      _minStockController.text = p.minStockAlert.toString();
      _barcodeController.text = p.barcode ?? '';

      _selectedBrand = p.brand.trim().isNotEmpty ? p.brand.trim() : 'General';
      _selectedCategory = p.category.trim().isNotEmpty ? p.category.trim() : 'General';
    } else {
      _selectedBrand = 'General';
      _selectedCategory = 'General';
      _brandController.text = 'General';
      _categoryController.text = 'General';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _categoryController.dispose();
    _purchasePriceController.dispose();
    _sellingPriceController.dispose();
    _currentStockController.dispose();
    _minStockController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  // Edit / Rename Brand
  Future<void> _editBrandName(String oldBrand) async {
    final editController = TextEditingController(text: oldBrand);
    final newBrand = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.edit_rounded, color: Color(0xFF00695C)),
            SizedBox(width: 8),
            Text('Edit Brand Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: TextField(
          controller: editController,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Brand Name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey.shade700)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00695C),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(context, editController.text.trim()),
            child: const Text('Update Brand', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (newBrand != null && newBrand.isNotEmpty && newBrand != oldBrand) {
      setState(() {
        if (_selectedBrand == oldBrand || _brandController.text == oldBrand) {
          _selectedBrand = newBrand;
          _brandController.text = newBrand;
        }
      });

      // Update existing products with oldBrand
      final products = ref.read(productsProvider).maybeWhen(
        data: (list) => list,
        orElse: () => <Product>[],
      );

      for (var p in products) {
        if (p.brand == oldBrand) {
          final updated = Product(
            id: p.id,
            name: p.name,
            brand: newBrand,
            category: p.category,
            purchasePrice: p.purchasePrice,
            sellingPrice: p.sellingPrice,
            currentStock: p.currentStock,
            minStockAlert: p.minStockAlert,
            barcode: p.barcode,
          );
          await ref.read(inventoryRepositoryProvider).updateProduct(updated);
        }
      }
      ref.invalidate(productsProvider);
    }
  }

  // Edit / Rename Category
  Future<void> _editCategoryName(String oldCat) async {
    final editController = TextEditingController(text: oldCat);
    final newCat = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.edit_rounded, color: Color(0xFF00695C)),
            SizedBox(width: 8),
            Text('Edit Category Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: TextField(
          controller: editController,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Category Name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey.shade700)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00695C),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(context, editController.text.trim()),
            child: const Text('Update Category', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (newCat != null && newCat.isNotEmpty && newCat != oldCat) {
      setState(() {
        if (_selectedCategory == oldCat || _categoryController.text == oldCat) {
          _selectedCategory = newCat;
          _categoryController.text = newCat;
        }
      });

      // Update existing products with oldCat
      final products = ref.read(productsProvider).maybeWhen(
        data: (list) => list,
        orElse: () => <Product>[],
      );

      for (var p in products) {
        if (p.category == oldCat) {
          final updated = Product(
            id: p.id,
            name: p.name,
            brand: p.brand,
            category: newCat,
            purchasePrice: p.purchasePrice,
            sellingPrice: p.sellingPrice,
            currentStock: p.currentStock,
            minStockAlert: p.minStockAlert,
            barcode: p.barcode,
          );
          await ref.read(inventoryRepositoryProvider).updateProduct(updated);
        }
      }
      ref.invalidate(productsProvider);
    }
  }

  void _showAddCustomBrandDialog() {
    final customBrandController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.branding_watermark_rounded, color: Color(0xFF00695C)),
            SizedBox(width: 8),
            Text('Add Custom Brand', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: TextField(
          controller: customBrandController,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Brand Name',
            hintText: 'e.g. Sony',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey.shade700)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00695C),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final typed = customBrandController.text.trim();
              if (typed.isNotEmpty) {
                setState(() {
                  _selectedBrand = typed;
                  _brandController.text = typed;
                });
                Navigator.pop(context);
              }
            },
            child: const Text('Add Brand', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAddCustomCategoryDialog() {
    final customCategoryController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.category_rounded, color: Color(0xFF00695C)),
            SizedBox(width: 8),
            Text('Add Custom Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: TextField(
          controller: customCategoryController,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Category Name',
            hintText: 'e.g. Toys',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey.shade700)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00695C),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final typed = customCategoryController.text.trim();
              if (typed.isNotEmpty) {
                setState(() {
                  _selectedCategory = typed;
                  _categoryController.text = typed;
                });
                Navigator.pop(context);
              }
            },
            child: const Text('Add Category', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // Fancy Brand Picker Bottom Sheet Modal with Edit Option
  void _showBrandPickerModal(List<String> brandOptions) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = brandOptions.where((b) => b.toLowerCase().contains(searchQuery.toLowerCase())).toList();
            return Container(
              height: MediaQuery.of(context).size.height * 0.65,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Handle indicator bar
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                  ),

                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.branding_watermark_rounded, color: Color(0xFF00695C)),
                            SizedBox(width: 8),
                            Text('Select Brand', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF00695C))),
                          ],
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _showAddCustomBrandDialog();
                          },
                          icon: const Icon(Icons.add_rounded, size: 18, color: Color(0xFF00695C)),
                          label: const Text('+ Add New', style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),

                  // Search Bar inside Modal
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      onChanged: (val) {
                        setModalState(() {
                          searchQuery = val;
                        });
                      },
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF00695C)),
                        hintText: 'Search brand...',
                        filled: true,
                        fillColor: const Color(0xFFF4F6F8),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const Divider(height: 16),

                  // Brands List
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final brand = filtered[index];
                        final isCustomBtn = brand == '+ Add Custom Brand';
                        final isSelected = _selectedBrand == brand;

                        if (isCustomBtn) {
                          return ListTile(
                            leading: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF00695C)),
                            title: const Text('+ Add Custom Brand', style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold)),
                            onTap: () {
                              Navigator.pop(context);
                              _showAddCustomBrandDialog();
                            },
                          );
                        }

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                          leading: Icon(
                            isSelected ? Icons.check_circle_rounded : Icons.branding_watermark_outlined,
                            color: isSelected ? const Color(0xFF00695C) : Colors.grey.shade400,
                          ),
                          title: Text(
                            brand,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? const Color(0xFF00695C) : Colors.black87,
                            ),
                          ),
                          trailing: IconButton(
                            icon: Icon(Icons.edit_outlined, size: 18, color: Colors.grey.shade600),
                            tooltip: 'Edit Brand Name',
                            onPressed: () {
                              Navigator.pop(context);
                              _editBrandName(brand);
                            },
                          ),
                          onTap: () {
                            setState(() {
                              _selectedBrand = brand;
                              _brandController.text = brand;
                            });
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Fancy Category Picker Bottom Sheet Modal with Edit Option
  void _showCategoryPickerModal(List<String> categoryOptions) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = categoryOptions.where((c) => c.toLowerCase().contains(searchQuery.toLowerCase())).toList();
            return Container(
              height: MediaQuery.of(context).size.height * 0.65,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Handle indicator bar
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                  ),

                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.category_rounded, color: Color(0xFF00695C)),
                            SizedBox(width: 8),
                            Text('Select Category', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF00695C))),
                          ],
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _showAddCustomCategoryDialog();
                          },
                          icon: const Icon(Icons.add_rounded, size: 18, color: Color(0xFF00695C)),
                          label: const Text('+ Add New', style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),

                  // Search Bar inside Modal
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      onChanged: (val) {
                        setModalState(() {
                          searchQuery = val;
                        });
                      },
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF00695C)),
                        hintText: 'Search category...',
                        filled: true,
                        fillColor: const Color(0xFFF4F6F8),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const Divider(height: 16),

                  // Categories List
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final cat = filtered[index];
                        final isCustomBtn = cat == '+ Add Custom Category';
                        final isSelected = _selectedCategory == cat;

                        if (isCustomBtn) {
                          return ListTile(
                            leading: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF00695C)),
                            title: const Text('+ Add Custom Category', style: TextStyle(color: Color(0xFF00695C), fontWeight: FontWeight.bold)),
                            onTap: () {
                              Navigator.pop(context);
                              _showAddCustomCategoryDialog();
                            },
                          );
                        }

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                          leading: Icon(
                            isSelected ? Icons.check_circle_rounded : Icons.category_outlined,
                            color: isSelected ? const Color(0xFF00695C) : Colors.grey.shade400,
                          ),
                          title: Text(
                            cat,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? const Color(0xFF00695C) : Colors.black87,
                            ),
                          ),
                          trailing: IconButton(
                            icon: Icon(Icons.edit_outlined, size: 18, color: Colors.grey.shade600),
                            tooltip: 'Edit Category Name',
                            onPressed: () {
                              Navigator.pop(context);
                              _editCategoryName(cat);
                            },
                          ),
                          onTap: () {
                            setState(() {
                              _selectedCategory = cat;
                              _categoryController.text = cat;
                            });
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveProduct() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter product name!'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    try {
      final isEditing = widget.product != null;
      final brandVal = _brandController.text.trim().isNotEmpty
          ? _brandController.text.trim()
          : (_selectedBrand ?? 'General');
      final catVal = _categoryController.text.trim().isNotEmpty
          ? _categoryController.text.trim()
          : (_selectedCategory ?? 'General');

      final p = Product(
        id: isEditing ? widget.product!.id : const Uuid().v4(),
        name: _nameController.text.trim(),
        brand: brandVal,
        category: catVal,
        purchasePrice: double.tryParse(_purchasePriceController.text) ?? 0.0,
        sellingPrice: double.tryParse(_sellingPriceController.text) ?? 0.0,
        currentStock: int.tryParse(_currentStockController.text) ?? 0,
        minStockAlert: int.tryParse(_minStockController.text) ?? 1,
        barcode: _barcodeController.text.trim().isNotEmpty ? _barcodeController.text.trim() : null,
      );

      if (isEditing) {
        await ref.read(inventoryRepositoryProvider).updateProduct(p);
      } else {
        await ref.read(inventoryRepositoryProvider).addProduct(p);
      }
      ref.invalidate(productsProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF00695C),
            behavior: SnackBarBehavior.floating,
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text('Product "${p.name}" ${isEditing ? "updated" : "added"} successfully!')),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving product: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteProduct() async {
    if (widget.product == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Product', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete "${widget.product!.name}"?'),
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
        await ref.read(inventoryRepositoryProvider).deleteProduct(widget.product!.id);
        ref.invalidate(productsProvider);

        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Product "${widget.product!.name}" deleted successfully.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting product: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingProducts = ref.watch(productsProvider).maybeWhen(
      data: (list) => list,
      orElse: () => <Product>[],
    );

    // Build dynamic Brands list
    final Set<String> brandSet = Set.from(_defaultBrands);
    for (var p in existingProducts) {
      if (p.brand.trim().isNotEmpty) brandSet.add(p.brand.trim());
    }
    if (_selectedBrand != null && _selectedBrand!.isNotEmpty) {
      brandSet.add(_selectedBrand!);
    }
    final List<String> brandOptions = brandSet.toList()..sort();
    brandOptions.add('+ Add Custom Brand');

    // Build dynamic Categories list
    final Set<String> categorySet = Set.from(_defaultCategories);
    for (var p in existingProducts) {
      if (p.category.trim().isNotEmpty) categorySet.add(p.category.trim());
    }
    if (_selectedCategory != null && _selectedCategory!.isNotEmpty) {
      categorySet.add(_selectedCategory!);
    }
    final List<String> categoryOptions = categorySet.toList()..sort();
    categoryOptions.add('+ Add Custom Category');

    final isEditing = widget.product != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00695C),
        elevation: 0,
        title: Text(
          isEditing ? 'Edit Product' : 'Add New Product',
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.white),
              onPressed: _deleteProduct,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Banner Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF004D40), Color(0xFF00796B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF004D40).withOpacity(0.25), blurRadius: 10, offset: const Offset(0, 4)),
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
                    child: const Icon(Icons.inventory_2_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEditing ? 'Update Inventory Item' : 'New Inventory Item',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Manage pricing, stock alerts & product tags',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Card 1: Basic Details & Fancy Modal Pickers
            _buildCardWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Product Info', Icons.info_outline_rounded),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nameController,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.shopping_bag_outlined, color: Color(0xFF00695C)),
                      labelText: 'Product Name *',
                      hintText: 'e.g. Chair - 5 year warranty',
                      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                      filled: true,
                      fillColor: const Color(0xFFFAFAFA),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Brand & Category Fancy Selector Fields (No overflow error guaranteed!)
                  Row(
                    children: [
                      // Fancy Brand Field Card
                      Expanded(
                        child: InkWell(
                          onTap: () => _showBrandPickerModal(brandOptions),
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
                                const Icon(Icons.branding_watermark_rounded, color: Color(0xFF00695C), size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('Brand', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                      const SizedBox(height: 2),
                                      Text(
                                        _selectedBrand ?? 'General',
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.arrow_drop_down_rounded, color: Colors.grey.shade600),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Fancy Category Field Card
                      Expanded(
                        child: InkWell(
                          onTap: () => _showCategoryPickerModal(categoryOptions),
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
                                const Icon(Icons.category_rounded, color: Color(0xFF00695C), size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('Category', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                      const SizedBox(height: 2),
                                      Text(
                                        _selectedCategory ?? 'General',
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.arrow_drop_down_rounded, color: Colors.grey.shade600),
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

            // Card 2: Pricing & Stock
            _buildCardWrapper(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Pricing & Stock', Icons.monetization_on_rounded),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _purchasePriceController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            labelText: 'Purchase Price (₹)',
                            prefixText: '₹ ',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _sellingPriceController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                          decoration: InputDecoration(
                            labelText: 'Selling Price (₹)',
                            prefixText: '₹ ',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _currentStockController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            labelText: 'Current Stock',
                            hintText: 'e.g. 50',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _minStockController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            labelText: 'Min Stock Alert',
                            hintText: 'e.g. 5',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _barcodeController,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Barcode (Optional)',
                      hintText: 'Scan or type barcode',
                      prefixIcon: const Icon(Icons.qr_code_scanner_rounded, color: Color(0xFF00695C)),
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

            // Save Product Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _saveProduct,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00695C),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 4,
                ),
                icon: const Icon(Icons.save_rounded, color: Colors.white, size: 22),
                label: Text(
                  isEditing ? 'UPDATE PRODUCT' : 'SAVE PRODUCT',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 0.5),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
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
        Icon(icon, size: 18, color: const Color(0xFF00695C)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color(0xFF00695C),
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
