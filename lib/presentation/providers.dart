import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;

import '../data/repositories/split_trade_repository.dart';
import '../data/repositories/firestore_inventory_repository.dart';
import '../data/repositories/firestore_party_repository.dart';
import '../domain/entities/transaction.dart';
import '../domain/entities/product.dart';
import '../domain/entities/product_ledger_entry.dart';
import '../domain/entities/party.dart';
import '../domain/entities/staff_member.dart';
import '../domain/repositories/i_split_trade_repository.dart';
import '../domain/repositories/i_inventory_repository.dart';
import '../domain/repositories/i_party_repository.dart';

final splitTradeRepositoryProvider = Provider<ISplitTradeRepository>((ref) {
  return SplitTradeRepository();
});

final transactionsProvider = FutureProvider<List<Transaction>>((ref) async {
  final repository = ref.watch(splitTradeRepositoryProvider);
  return await repository.getAllTransactions();
});

final netProfitProvider = FutureProvider<double>((ref) async {
  final repository = ref.watch(splitTradeRepositoryProvider);
  await ref.watch(transactionsProvider.future);
  return await repository.calculateNetProfit();
});

final partnerSplitProvider = FutureProvider<double>((ref) async {
  final netProfit = await ref.watch(netProfitProvider.future);
  final repository = ref.watch(splitTradeRepositoryProvider);
  return repository.getPartnerSplit(netProfit);
});

// Inventory Providers
final inventoryRepositoryProvider = Provider<IInventoryRepository>((ref) {
  return FirestoreInventoryRepository();
});

final productsProvider = FutureProvider<List<Product>>((ref) async {
  final repository = ref.watch(inventoryRepositoryProvider);
  return await repository.getProducts();
});

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void setQuery(String query) => state = query;
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(SearchQueryNotifier.new);

class SortOrderNotifier extends Notifier<String> {
  @override
  String build() => 'Name (A-Z)';
  void setSortOrder(String order) => state = order;
}

final sortOrderProvider = NotifierProvider<SortOrderNotifier, String>(SortOrderNotifier.new);

class LowStockFilterNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
  void setLowStock(bool val) => state = val;
}

final lowStockFilterProvider = NotifierProvider<LowStockFilterNotifier, bool>(LowStockFilterNotifier.new);

class CategoryFilterNotifier extends Notifier<String> {
  @override
  String build() => 'All';
  void setCategory(String category) => state = category;
}

final categoryFilterProvider = NotifierProvider<CategoryFilterNotifier, String>(CategoryFilterNotifier.new);

class CategoryWiseViewNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
  void setView(bool val) => state = val;
}

final categoryWiseViewProvider = NotifierProvider<CategoryWiseViewNotifier, bool>(CategoryWiseViewNotifier.new);

final filteredProductsProvider = Provider<List<Product>>((ref) {
  final productsAsync = ref.watch(productsProvider);
  final searchQuery = ref.watch(searchQueryProvider).toLowerCase();
  final sortOrder = ref.watch(sortOrderProvider);
  final onlyLowStock = ref.watch(lowStockFilterProvider);
  final selectedCategory = ref.watch(categoryFilterProvider);

  return productsAsync.maybeWhen(
    data: (products) {
      var filtered = products.where((product) {
        final matchesSearch = product.name.toLowerCase().contains(searchQuery) ||
                              product.brand.toLowerCase().contains(searchQuery) ||
                              product.category.toLowerCase().contains(searchQuery);
        final matchesLowStock = !onlyLowStock || product.currentStock <= product.minStockAlert;
        final matchesCategory = selectedCategory == 'All' ||
            product.category.trim().toLowerCase() == selectedCategory.trim().toLowerCase();
        return matchesSearch && matchesLowStock && matchesCategory;
      }).toList();

      if (sortOrder == 'Name (A-Z)') {
        filtered.sort((a, b) => a.name.compareTo(b.name));
      } else if (sortOrder == 'Price (Low to High)') {
        filtered.sort((a, b) => a.sellingPrice.compareTo(b.sellingPrice));
      } else if (sortOrder == 'Price (High to Low)') {
        filtered.sort((a, b) => b.sellingPrice.compareTo(a.sellingPrice));
      }

      return filtered;
    },
    orElse: () => [],
  );
});

// Ledger Provider
final productLedgerProvider = FutureProvider.family<List<ProductLedgerEntry>, String>((ref, productId) async {
  final repository = ref.watch(inventoryRepositoryProvider);
  return await repository.getLedger(productId);
});

// Party Providers
final partyRepositoryProvider = Provider<IPartyRepository>((ref) {
  return FirestorePartyRepository();
});

class PartiesNotifier extends AsyncNotifier<List<Party>> {
  @override
  Future<List<Party>> build() async {
    final repository = ref.watch(partyRepositoryProvider);
    return await repository.getParties();
  }

  Future<void> addParty(Party party) async {
    final repository = ref.read(partyRepositoryProvider);
    await repository.addParty(party);
    state = AsyncData(await repository.getParties());
  }

  Future<void> updateParty(Party party) async {
    final repository = ref.read(partyRepositoryProvider);
    await repository.updateParty(party);
    state = AsyncData(await repository.getParties());
  }

  Future<void> deleteParty(String partyId) async {
    final repository = ref.read(partyRepositoryProvider);
    await repository.deleteParty(partyId);
    state = AsyncData(await repository.getParties());
  }
}

final partiesProvider = AsyncNotifierProvider<PartiesNotifier, List<Party>>(PartiesNotifier.new);

class PartySearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void setQuery(String query) => state = query;
}

final partySearchQueryProvider = NotifierProvider<PartySearchQueryNotifier, String>(PartySearchQueryNotifier.new);

enum PartyFilterType { all, customer, supplier }

class PartyFilterTypeNotifier extends Notifier<PartyFilterType> {
  @override
  PartyFilterType build() => PartyFilterType.all;
  void setFilter(PartyFilterType filter) => state = filter;
}

final partyFilterTypeProvider = NotifierProvider<PartyFilterTypeNotifier, PartyFilterType>(PartyFilterTypeNotifier.new);

final filteredPartiesProvider = Provider<List<Party>>((ref) {
  final partiesAsync = ref.watch(partiesProvider);
  final searchQuery = ref.watch(partySearchQueryProvider).toLowerCase();
  final filterType = ref.watch(partyFilterTypeProvider);

  return partiesAsync.maybeWhen(
    data: (parties) {
      return parties.where((party) {
        final matchesSearch = party.name.toLowerCase().contains(searchQuery) ||
            party.phone.toLowerCase().contains(searchQuery);

        final matchesFilter = (filterType == PartyFilterType.all) ||
            (filterType == PartyFilterType.customer && (party.type == PartyType.customer || party.type == PartyType.both)) ||
            (filterType == PartyFilterType.supplier && (party.type == PartyType.supplier || party.type == PartyType.both));

        return matchesSearch && matchesFilter;
      }).toList();
    },
    orElse: () => [],
  );
});

// Expense Categories Provider
class ExpenseCategoryItem {
  String name;
  double spent;
  List<String> subcategories;

  ExpenseCategoryItem({
    required this.name,
    this.spent = 0.0,
    required this.subcategories,
  });
}

class ExpenseCategoriesNotifier extends Notifier<List<ExpenseCategoryItem>> {
  static List<ExpenseCategoryItem>? _persistentCategories;

  @override
  List<ExpenseCategoryItem> build() {
    if (_persistentCategories != null) {
      return List.from(_persistentCategories!);
    }
    _persistentCategories = [
      ExpenseCategoryItem(
        name: 'Home Expense',
        spent: 0.0,
        subcategories: ['Groceries', 'Rent', 'Utilities', 'Education', 'Medical', 'Other'],
      ),
      ExpenseCategoryItem(
        name: 'Shop Expense',
        spent: 0.0,
        subcategories: ['Rent', 'Salaries'],
      ),
    ];
    _fetchFromFirestore();
    return List.from(_persistentCategories!);
  }

  Future<void> _fetchFromFirestore() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_settings')
          .doc('expense_categories')
          .get()
          .timeout(const Duration(seconds: 3));
      if (doc.exists && doc.data() != null && doc.data()!['categories'] != null) {
        final List list = doc.data()!['categories'];
        final loaded = list.map((item) {
          return ExpenseCategoryItem(
            name: item['name'] ?? '',
            spent: (item['spent'] ?? 0.0).toDouble(),
            subcategories: List<String>.from(item['subcategories'] ?? []),
          );
        }).toList();
        if (loaded.isNotEmpty) {
          _persistentCategories = loaded;
          state = List.from(loaded);
        }
      }
    } catch (_) {}
  }

  Future<void> _saveToFirestore() async {
    try {
      final data = state.map((cat) => {
        'name': cat.name,
        'spent': cat.spent,
        'subcategories': cat.subcategories,
      }).toList();
      await FirebaseFirestore.instance
          .collection('app_settings')
          .doc('expense_categories')
          .set({'categories': data})
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  void addCategory(String name) {
    if (name.trim().isEmpty) return;
    state = [
      ...state,
      ExpenseCategoryItem(name: name.trim(), subcategories: []),
    ];
    _persistentCategories = List.from(state);
    _saveToFirestore();
  }

  void updateCategory(int index, String newName) {
    if (newName.trim().isEmpty) return;
    final updated = List<ExpenseCategoryItem>.from(state);
    updated[index] = ExpenseCategoryItem(
      name: newName.trim(),
      spent: updated[index].spent,
      subcategories: List.from(updated[index].subcategories),
    );
    state = updated;
    _persistentCategories = List.from(state);
    _saveToFirestore();
  }

  void deleteCategory(int index) {
    final updated = List<ExpenseCategoryItem>.from(state);
    updated.removeAt(index);
    state = updated;
    _persistentCategories = List.from(state);
    _saveToFirestore();
  }

  void addSubcategory(int categoryIndex, String subName) {
    if (subName.trim().isEmpty) return;
    final updated = List<ExpenseCategoryItem>.from(state);
    final cat = updated[categoryIndex];
    final newSubs = List<String>.from(cat.subcategories)..add(subName.trim());
    updated[categoryIndex] = ExpenseCategoryItem(
      name: cat.name,
      spent: cat.spent,
      subcategories: newSubs,
    );
    state = updated;
    _persistentCategories = List.from(state);
    _saveToFirestore();
  }

  void removeSubcategory(int categoryIndex, int subIndex) {
    final updated = List<ExpenseCategoryItem>.from(state);
    final cat = updated[categoryIndex];
    final newSubs = List<String>.from(cat.subcategories)..removeAt(subIndex);
    updated[categoryIndex] = ExpenseCategoryItem(
      name: cat.name,
      spent: cat.spent,
      subcategories: newSubs,
    );
    state = updated;
    _persistentCategories = List.from(state);
    _saveToFirestore();
  }
}

final expenseCategoriesProvider = NotifierProvider<ExpenseCategoriesNotifier, List<ExpenseCategoryItem>>(
  ExpenseCategoriesNotifier.new,
);

// Staff Management Provider
class StaffNotifier extends Notifier<List<StaffMember>> {
  static List<StaffMember>? _persistentStaff;

  @override
  List<StaffMember> build() {
    if (_persistentStaff != null) {
      return List.from(_persistentStaff!);
    }
    _persistentStaff = [
      StaffMember(
        id: 'staff_1',
        name: 'Rahul Sharma',
        role: 'Manager',
        phone: '9876543210',
        dailySalary: 800.0,
        joiningDate: DateTime.now().subtract(const Duration(days: 120)),
      ),
      StaffMember(
        id: 'staff_2',
        name: 'Amit Kumar',
        role: 'Sales Executive',
        phone: '9812345678',
        dailySalary: 600.0,
        joiningDate: DateTime.now().subtract(const Duration(days: 90)),
      ),
      StaffMember(
        id: 'staff_3',
        name: 'Pooja Verma',
        role: 'Billing Staff',
        phone: '9898765432',
        dailySalary: 550.0,
        joiningDate: DateTime.now().subtract(const Duration(days: 60)),
      ),
      StaffMember(
        id: 'staff_4',
        name: 'Vikram Singh',
        role: 'Store Helper',
        phone: '9765432109',
        dailySalary: 450.0,
        joiningDate: DateTime.now().subtract(const Duration(days: 30)),
      ),
    ];
    _fetchFromFirestore();
    return List.from(_persistentStaff!);
  }

  Future<void> _fetchFromFirestore() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_settings')
          .doc('staff_list')
          .get()
          .timeout(const Duration(seconds: 3));
      if (doc.exists && doc.data() != null && doc.data()!['staff'] != null) {
        final List list = doc.data()!['staff'];
        final loaded = list.map((item) => StaffMember.fromMap(Map<String, dynamic>.from(item))).toList();
        if (loaded.isNotEmpty) {
          _persistentStaff = loaded;
          state = List.from(loaded);
        }
      }
    } catch (_) {}
  }

  Future<void> _saveToFirestore() async {
    try {
      final data = state.map((s) => s.toMap()).toList();
      await FirebaseFirestore.instance
          .collection('app_settings')
          .doc('staff_list')
          .set({'staff': data})
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  void addStaff(StaffMember staff) {
    state = [...state, staff];
    _persistentStaff = List.from(state);
    _saveToFirestore();
  }

  void updateStaff(StaffMember staff) {
    final updated = List<StaffMember>.from(state);
    final index = updated.indexWhere((s) => s.id == staff.id);
    if (index != -1) {
      updated[index] = staff;
      state = updated;
      _persistentStaff = List.from(state);
      _saveToFirestore();
    }
  }

  void deleteStaff(String staffId) {
    state = state.where((s) => s.id != staffId).toList();
    _persistentStaff = List.from(state);
    _saveToFirestore();
  }
}

final staffProvider = NotifierProvider<StaffNotifier, List<StaffMember>>(
  StaffNotifier.new,
);

// Attendance Notifier Key: "${staffId}_${yyyy-MM-dd}"
class AttendanceNotifier extends Notifier<Map<String, AttendanceStatus>> {
  static Map<String, AttendanceStatus>? _persistentAttendance;

  @override
  Map<String, AttendanceStatus> build() {
    if (_persistentAttendance != null) {
      return Map.from(_persistentAttendance!);
    }
    _persistentAttendance = {};
    _fetchFromFirestore();
    return Map.from(_persistentAttendance!);
  }

  String _getKey(String staffId, DateTime date) {
    final yyyy = date.year.toString().padLeft(4, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    return '${staffId}_${yyyy}-${mm}-${dd}';
  }

  Future<void> _fetchFromFirestore() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('app_settings')
          .doc('attendance_records')
          .get()
          .timeout(const Duration(seconds: 3));
      if (doc.exists && doc.data() != null && doc.data()!['records'] != null) {
        final Map<String, dynamic> rawMap = Map<String, dynamic>.from(doc.data()!['records']);
        final Map<String, AttendanceStatus> loaded = {};
        rawMap.forEach((key, val) {
          loaded[key] = AttendanceStatus.values.firstWhere(
            (e) => e.name == val,
            orElse: () => AttendanceStatus.present,
          );
        });
        _persistentAttendance = loaded;
        state = Map.from(loaded);
      }
    } catch (_) {}
  }

  Future<void> _saveToFirestore() async {
    try {
      final Map<String, String> data = {};
      state.forEach((key, status) {
        data[key] = status.name;
      });
      await FirebaseFirestore.instance
          .collection('app_settings')
          .doc('attendance_records')
          .set({'records': data})
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  AttendanceStatus getStatus(String staffId, DateTime date) {
    final key = _getKey(staffId, date);
    return state[key] ?? AttendanceStatus.present;
  }

  void setStatus(String staffId, DateTime date, AttendanceStatus status) {
    final key = _getKey(staffId, date);
    final updated = Map<String, AttendanceStatus>.from(state);
    updated[key] = status;
    state = updated;
    _persistentAttendance = Map.from(state);
    _saveToFirestore();
  }
}

final attendanceProvider = NotifierProvider<AttendanceNotifier, Map<String, AttendanceStatus>>(
  AttendanceNotifier.new,
);

// Navigation & Tab Filter Notifiers
class MainTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void setTab(int index) => state = index;
}

final mainTabProvider = NotifierProvider<MainTabNotifier, int>(MainTabNotifier.new);

class ReportsTabNotifier extends Notifier<int> {
  @override
  int build() => 5;
  void setTab(int index) => state = index;
}

final reportsTabProvider = NotifierProvider<ReportsTabNotifier, int>(ReportsTabNotifier.new);

class LedgerTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void setTab(int index) => state = index;
}

final ledgerTabProvider = NotifierProvider<LedgerTabNotifier, int>(LedgerTabNotifier.new);

class InventoryFilterNotifier extends Notifier<String> {
  @override
  String build() => 'All';
  void setFilter(String filter) => state = filter;
}

final inventoryFilterProvider = NotifierProvider<InventoryFilterNotifier, String>(InventoryFilterNotifier.new);


