class Product {
  final String id;
  final String name;
  final String brand;
  final String category;
  final double purchasePrice;
  final double sellingPrice;
  final int currentStock;
  final int minStockAlert;
  final String? barcode;

  Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.currentStock,
    required this.minStockAlert,
    this.barcode,
  });

  Product copyWith({
    String? id,
    String? name,
    String? brand,
    String? category,
    double? purchasePrice,
    double? sellingPrice,
    int? currentStock,
    int? minStockAlert,
    String? barcode,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      currentStock: currentStock ?? this.currentStock,
      minStockAlert: minStockAlert ?? this.minStockAlert,
      barcode: barcode ?? this.barcode,
    );
  }
}
