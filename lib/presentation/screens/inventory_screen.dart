import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/product.dart';
import '../providers.dart';
import 'add_product_screen.dart';
import 'product_ledger_screen.dart';

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredProducts = ref.watch(filteredProductsProvider);
    final productsAsync = ref.watch(productsProvider);
    final onlyLowStock = ref.watch(lowStockFilterProvider);
    final sortOrder = ref.watch(sortOrderProvider);
    final selectedCategory = ref.watch(categoryFilterProvider);
    final isCategoryWise = ref.watch(categoryWiseViewProvider);

    final currencyFormatter = NumberFormat.currency(symbol: '₹', decimalDigits: 2);

    // Extract all unique categories from products list
    final List<Product> allProducts = productsAsync.maybeWhen(
      data: (list) => list,
      orElse: () => [],
    );

    final Set<String> categoriesSet = {'All'};
    for (var p in allProducts) {
      if (p.category.trim().isNotEmpty) {
        categoriesSet.add(p.category.trim());
      }
    }
    final List<String> categoriesList = categoriesSet.toList();

    // Group products by Category for Category-wise view
    final Map<String, List<Product>> categoryGroups = {};
    for (var p in filteredProducts) {
      final cat = p.category.trim().isNotEmpty ? p.category.trim() : 'General';
      categoryGroups.putIfAbsent(cat, () => []).add(p);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00695C),
        elevation: 0,
        leading: const Icon(Icons.inventory_2_rounded, color: Colors.white),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Product Inventory',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
            ),
            Text(
              '${filteredProducts.length} ${filteredProducts.length == 1 ? "Item" : "Items"}${selectedCategory != "All" ? " • $selectedCategory" : ""}',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          // Low Stock Toggle Chip/Button
          TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () {
              ref.read(lowStockFilterProvider.notifier).toggle();
            },
            icon: Icon(
              Icons.warning_amber_rounded,
              size: 16,
              color: onlyLowStock ? const Color(0xFFFFB74D) : Colors.white70,
            ),
            label: Text(
              'Low Stock',
              style: TextStyle(
                color: onlyLowStock ? const Color(0xFFFFB74D) : Colors.white70,
                fontWeight: onlyLowStock ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Category-wise View Toggle Action Icon
          IconButton(
            tooltip: isCategoryWise ? 'Show All Products' : 'Group Category Wise',
            icon: Icon(
              isCategoryWise ? Icons.grid_view_rounded : Icons.category_rounded,
              color: isCategoryWise ? const Color(0xFF80CBC4) : Colors.white,
            ),
            onPressed: () {
              ref.read(categoryWiseViewProvider.notifier).toggle();
            },
          ),
          IconButton(
            tooltip: 'Add New Product',
            icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddProductScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Top Controls Container (Search, Category View Toggle Pill, Category Chips, Sort)
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Search Bar + Category Wise View Switch Button Row
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (val) {
                          ref.read(searchQueryProvider.notifier).setQuery(val);
                        },
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF00695C)),
                          hintText: 'Search by Name, Brand, Category',
                          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                          filled: true,
                          fillColor: const Color(0xFFFAFAFA),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 1.8)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Fancy Category Wise View Toggle Button
                    InkWell(
                      onTap: () {
                        ref.read(categoryWiseViewProvider.notifier).toggle();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        decoration: BoxDecoration(
                          color: isCategoryWise ? const Color(0xFF00695C) : const Color(0xFFE0F2F1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCategoryWise ? const Color(0xFF00695C) : const Color(0xFFB2DFDB),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isCategoryWise ? Icons.category_rounded : Icons.view_list_rounded,
                              size: 18,
                              color: isCategoryWise ? Colors.white : const Color(0xFF00695C),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isCategoryWise ? 'Grouped' : 'Category',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isCategoryWise ? Colors.white : const Color(0xFF00695C),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Category Chips Selector Bar
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categoriesList.length,
                    separatorBuilder: (context, index) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final cat = categoriesList[index];
                      final isSelected = selectedCategory == cat;
                      final int count = cat == 'All'
                          ? allProducts.length
                          : allProducts.where((p) => p.category.trim().toLowerCase() == cat.toLowerCase()).length;

                      return ChoiceChip(
                        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          '$cat ${count > 0 ? "($count)" : ""}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : const Color(0xFF00695C),
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: const Color(0xFF00695C),
                        backgroundColor: const Color(0xFFF0FDF4),
                        onSelected: (selected) {
                          if (selected) {
                            ref.read(categoryFilterProvider.notifier).setCategory(cat);
                          }
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),

                // Sort Dropdown Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.sort_rounded, size: 16, color: Color(0xFF00695C)),
                        const SizedBox(width: 4),
                        Text('Sort By:', style: TextStyle(color: Colors.grey.shade700, fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: sortOrder,
                          isDense: true,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                          items: const [
                            DropdownMenuItem(value: 'Name (A-Z)', child: Text('Name (A-Z)')),
                            DropdownMenuItem(value: 'Price (Low to High)', child: Text('Price (Low to High)')),
                            DropdownMenuItem(value: 'Price (High to Low)', child: Text('Price (High to Low)')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              ref.read(sortOrderProvider.notifier).setSortOrder(val);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Main Products View (Normal List vs Category-Wise Grouped View)
          Expanded(
            child: productsAsync.when(
              data: (_) {
                if (filteredProducts.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_rounded, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        Text(
                          'No products match your filters.',
                          style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00695C),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () {
                            ref.read(searchQueryProvider.notifier).setQuery('');
                            ref.read(categoryFilterProvider.notifier).setCategory('All');
                            if (onlyLowStock) ref.read(lowStockFilterProvider.notifier).toggle();
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 18, color: Colors.white),
                          label: const Text('Reset All Filters', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                }

                // If Category-Wise View is active
                if (isCategoryWise) {
                  final categoryKeys = categoryGroups.keys.toList()..sort();
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: categoryKeys.length,
                    itemBuilder: (context, catIndex) {
                      final catName = categoryKeys[catIndex];
                      final catProducts = categoryGroups[catName]!;

                      return _CategoryGroupSection(
                        categoryName: catName,
                        products: catProducts,
                        currencyFormatter: currencyFormatter,
                        buildProductCard: _buildProductCard,
                      );
                    },
                  );
                }

                // Standard Product List View
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];
                    return _buildProductCard(context, ref, product, currencyFormatter);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFF00695C))),
              error: (err, stack) => Center(child: Text('Error: $err')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, WidgetRef ref, Product product, NumberFormat currencyFormatter) {
    final isLowStock = product.currentStock <= product.minStockAlert;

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
              // Left Accent Status Line (Red/Orange if low stock, Green if in stock)
              Container(
                width: 5,
                color: isLowStock ? const Color(0xFFE53935) : const Color(0xFF2E7D32),
              ),
              Expanded(
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProductLedgerScreen(product: product),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                product.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF263238)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              currencyFormatter.format(product.sellingPrice),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF00695C)),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert_rounded, color: Colors.grey, size: 20),
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => AddProductScreen(product: product)),
                                  );
                                } else if (value == 'delete') {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                      title: const Text('Delete Product', style: TextStyle(fontWeight: FontWeight.bold)),
                                      content: Text('Are you sure you want to delete "${product.name}"?'),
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
                                    await ref.read(inventoryRepositoryProvider).deleteProduct(product.id);
                                    ref.invalidate(productsProvider);
                                  }
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_rounded, size: 18, color: Color(0xFF00695C)),
                                      SizedBox(width: 8),
                                      Text('Edit Product'),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
                                      SizedBox(width: 8),
                                      Text('Delete Product', style: TextStyle(color: Colors.red)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (product.brand.trim().isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE0F2F1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  product.brand,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF00695C)),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                product.category.trim().isNotEmpty ? product.category : 'General',
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isLowStock ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                                  size: 16,
                                  color: isLowStock ? const Color(0xFFE53935) : const Color(0xFF2E7D32),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Stock: ${product.currentStock}',
                                  style: TextStyle(
                                    color: isLowStock ? const Color(0xFFE53935) : const Color(0xFF2E7D32),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Min Alert: ${product.minStockAlert}',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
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
}

class _CategoryGroupSection extends StatefulWidget {
  final String categoryName;
  final List<Product> products;
  final NumberFormat currencyFormatter;
  final Widget Function(BuildContext, WidgetRef, Product, NumberFormat) buildProductCard;

  const _CategoryGroupSection({
    required this.categoryName,
    required this.products,
    required this.currencyFormatter,
    required this.buildProductCard,
  });

  @override
  State<_CategoryGroupSection> createState() => _CategoryGroupSectionState();
}

class _CategoryGroupSectionState extends State<_CategoryGroupSection> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category Group Accordion Header Banner
            InkWell(
              onTap: () {
                setState(() {
                  _isExpanded = !_isExpanded;
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.only(top: 8, bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2F1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFB2DFDB)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        AnimatedRotation(
                          turns: _isExpanded ? 0.25 : 0.0, // 90 degree rotation
                          duration: const Duration(milliseconds: 200),
                          child: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF00695C)),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.category_rounded, size: 18, color: Color(0xFF00695C)),
                        const SizedBox(width: 8),
                        Text(
                          widget.categoryName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF00695C)),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00695C),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${widget.products.length} ${widget.products.length == 1 ? "Item" : "Items"}',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          _isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                          color: const Color(0xFF00695C),
                          size: 22,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Animated Expandable Content
            AnimatedCrossFade(
              firstChild: Column(
                children: widget.products
                    .map((product) => widget.buildProductCard(context, ref, product, widget.currencyFormatter))
                    .toList(),
              ),
              secondChild: const SizedBox.shrink(),
              crossFadeState: _isExpanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
              duration: const Duration(milliseconds: 250),
            ),
          ],
        );
      },
    );
  }
}
